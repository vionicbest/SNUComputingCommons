# SNU Computing Commons 웹사이트

https://computingcommons.snu.ac.kr — 서울대학교 컴퓨팅 커먼즈 소개 및 기부 안내 사이트.

- SvelteKit 1 + `@sveltejs/adapter-node` (Node 서버 하나로 동작)
- 페이지: `/` (소개), `/donate` (기부 신청 폼), `/thanks` (신청 완료)
- 기부 신청 API: `POST /api/donate` → Google 시트에 한 줄 추가 + 서버 로컬 백업 파일에 기록
  - 코드: `src/routes/api/donate/+server.ts`, `src/lib/server/donations.ts`
  - 시트 열 순서: `신청시각(KST) | 이름 | 전화번호 | 이메일`
- 프로세스 관리: pm2 (`ecosystem.config.cjs`), 앞단: nginx + Let's Encrypt (`deploy/nginx-computingcommons.conf`)

## 로컬 개발

```bash
npm ci
npm run dev        # http://localhost:5173
```

## 서버 배포 (Ubuntu 기준)

### 1. 준비물
```bash
# Node.js 20 이상 (예: NodeSource)
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs nginx certbot python3-certbot-nginx git libnginx-mod-http-headers-more-filter
```
- 도메인 `computingcommons.snu.ac.kr` 의 DNS(A 레코드)가 새 서버 IP를 가리켜야 합니다 (학교 정보화본부 요청 필요할 수 있음).
- 방화벽은 80, 443만 열면 됩니다. (예전 `:8000` 백엔드는 더 이상 쓰지 않습니다.)

### 2. 코드 받고 빌드
```bash
git clone https://github.com/vionicbest/SNUComputingCommons.git
cd SNUComputingCommons
npm ci
npm run build
cp .env.example .env   # 값 채우기 (아래 3번)
```

### 3. Google 시트 연동
1. [Google Cloud Console](https://console.cloud.google.com/)에서 프로젝트 생성 → **Google Sheets API** 사용 설정
2. IAM → 서비스 계정 생성 → 키 추가 → JSON 다운로드
3. 키 파일을 서버의 저장소 밖에 두기:
   ```bash
   sudo mkdir -p /etc/computingcommons
   sudo mv service-account.json /etc/computingcommons/
   sudo chown $USER /etc/computingcommons/service-account.json
   chmod 600 /etc/computingcommons/service-account.json
   ```
4. 기록할 구글 시트에서 **공유 → 서비스 계정 이메일(`...@...iam.gserviceaccount.com`)을 편집자로 추가**
5. `.env`에 `GOOGLE_SHEET_ID`(시트 주소 그대로 가능), `GOOGLE_SHEET_RANGE`(탭 이름), `GOOGLE_SERVICE_ACCOUNT_FILE` 입력

시트를 아직 연결하지 않아도 사이트는 정상 동작하며, 신청 내역은 `data/donations.jsonl`에 쌓입니다.
(`synced: "no"`인 줄은 시트에 들어가지 않은 신청 → 연동 후 시트에 직접 옮겨 주세요.)

### 4. 실행 (pm2)
```bash
npx pm2 start ecosystem.config.cjs
npx pm2 save
npx pm2 startup      # 출력되는 sudo 명령을 그대로 실행 → 재부팅 시 자동 시작
curl -I http://127.0.0.1:3000   # 200 이면 OK
```

### 5. nginx + HTTPS
학교 정책상 80·443 포트는 **웹 취약점 점검(WSCAN) 통과 후** 외부에 열립니다.
`deploy/` 의 nginx 설정은 WSCAN 조치 가이드 항목(보안 헤더, 서버 버전 숨김, GET/POST 외 메소드 차단,
Host 헤더 검증, 캐시 통제, HTTPS 강제)을 반영해 두었습니다.

1. 인증서 준비: 학교/상용 인증서 또는 Let's Encrypt
   - 파일을 `/etc/ssl/computingcommons/fullchain.pem`, `privkey.pem` 에 두거나, 설정 파일의 경로를 바꿉니다.
   - 도메인 확인을 파일로 하는 경우 `static/.well-known/pki-validation/` 에 넣고 빌드하면 됩니다.
   - Let's Encrypt(HTTP 인증)는 80 포트가 외부에 열려 있어야 하므로, 포트가 닫혀 있으면 학교 인증서를 문의하세요.
2. 설치
   ```bash
   sudo cp deploy/nginx-security-headers.conf /etc/nginx/snippets/computingcommons-headers.conf
   sudo cp deploy/nginx-computingcommons.conf /etc/nginx/sites-available/computingcommons
   sudo ln -s /etc/nginx/sites-available/computingcommons /etc/nginx/sites-enabled/
   sudo rm -f /etc/nginx/sites-enabled/default
   sudo nginx -t && sudo systemctl reload nginx
   ```
3. 확인
   ```bash
   curl -sI https://computingcommons.snu.ac.kr/ | grep -iE "server|x-frame|nosniff|xss|referrer|cache|pragma|content-security"
   curl -s -o /dev/null -w "%{http_code}\n" -X OPTIONS https://computingcommons.snu.ac.kr/   # 403 이어야 함
   ```

### 업데이트 배포
```bash
git pull
npm ci
npm run build
npx pm2 restart computingcommons
```

### WSCAN 지적 사항 한 번에 적용
CSP `'unsafe-inline'`, `Server` 헤더, EC 256비트 인증서 키 지적을 서버에 적용하는 스크립트입니다.
pm2를 실행하는 계정으로, `sudo` 없이 실행합니다(필요한 곳에서 sudo 비밀번호를 묻습니다).
```bash
git pull
bash deploy/wscan-fix.sh
```
- 앱 빌드·재시작 → nginx 모듈 설치·설정 교체 → 인증서를 RSA 2048비트로 재발급(이미 RSA면 건너뜀) → 실제 주소 확인 순서로 진행하고, 항목별로 `[통과]`/`[실패]`를 출력합니다.
- 기존 nginx 설정은 `~/computingcommons-nginx-backup-날짜-시각/`에 백업되고, `nginx -t`가 실패하면 자동으로 되돌립니다. 지금 쓰는 인증서 경로는 새 설정에도 유지됩니다.

### 학교 인증서 설치
학교 인증서를 기본으로 쓰고, 만료 7일 전이 되면 Let's Encrypt(자동 갱신) 인증서로 넘어가게 하는 스크립트입니다.
학교에서 새 인증서 메일이 올 때마다 서버에서 한 번 실행합니다.
```bash
git pull
sudo bash deploy/cert.sh install
```
- 메일의 다운로드 주소, zip 비밀번호, (묻는 경우) 인증서 비밀번호를 차례로 입력하고, 마지막에 `ALL OK`가 나오면 끝입니다.
- 개인키·도메인·만료일·키 길이·체인을 먼저 검사하며, 맞지 않으면 쓰던 인증서를 그대로 둡니다.
- 상태 확인 `sudo cert.sh status`, 예비로 전환 `sudo cert.sh backup`, 학교 것으로 전환 `sudo cert.sh school`
- 인증서, 개인키, 비밀번호, 다운로드 주소는 저장소에 올리지 마세요. 자동 갱신을 위해 80 포트는 계속 열어 둡니다.

### 점검
- 로그: `npx pm2 logs computingcommons`
- 기부 폼 테스트 후 시트에 줄이 추가되는지, `data/donations.jsonl`에 기록되는지 확인
- `data/donations.jsonl`에는 개인정보(이름·전화번호·이메일)가 들어 있으므로 외부에 노출되지 않게 관리하세요.
