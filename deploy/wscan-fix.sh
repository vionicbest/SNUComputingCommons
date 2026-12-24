#!/usr/bin/env bash
# WSCAN 지적 3건(CSP 'unsafe-inline', Server 헤더, EC 256비트 인증서 키)을 서버에 한 번에 적용한다.
# 사용법 (pm2 를 실행하는 일반 계정으로, 저장소 폴더에서):
#   git pull && bash deploy/wscan-fix.sh
# 다시 실행해도 안전하다. 인증서가 이미 RSA 면 재발급하지 않는다.
set -euo pipefail

DOMAIN=computingcommons.snu.ac.kr
SITE=/etc/nginx/sites-enabled/computingcommons
SNIPPET=/etc/nginx/snippets/computingcommons-headers.conf
MIN_BITS=2048

step() { printf '\n== %s\n' "$*"; }
die() { printf '중단: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "sudo 없이 pm2 를 실행하는 계정으로 실행하세요. 필요한 곳에서만 sudo 를 씁니다."
cd "$(dirname "${BASH_SOURCE[0]}")/.."

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# ---------------------------------------------------------------- 사전 확인
step "사전 확인"
sudo test -f "$SITE" || die "$SITE 가 없습니다. README 의 nginx 설치를 먼저 하세요."
sudo test -f "$SNIPPET" || die "$SNIPPET 가 없습니다. README 의 nginx 설치를 먼저 하세요."

# 서버마다 인증서 경로가 다를 수 있으므로, 지금 쓰는 경로를 찾아 새 설정에 그대로 넣는다.
# (server_name 이 $DOMAIN 인 server 블록의 ssl_certificate / ssl_certificate_key)
sudo cat "$SITE" | tr -d '\r' > "$TMP/old.conf"
awk -v domain="$DOMAIN" '
  { sub(/#.*/, "") }
  depth == 0 && /server[ \t]*\{/ { named = 0; cert = ""; key = "" }
  $1 == "server_name" { for (i = 2; i <= NF; i++) { v = $i; sub(/;$/, "", v); if (v == domain) named = 1 } }
  $1 == "ssl_certificate" { cert = $2; sub(/;$/, "", cert) }
  $1 == "ssl_certificate_key" { key = $2; sub(/;$/, "", key) }
  {
    depth += gsub(/\{/, "{") - gsub(/\}/, "}")
    if (depth == 0 && named && cert != "" && key != "") { print cert; print key; exit }
  }
' "$TMP/old.conf" > "$TMP/cert-paths"
CERT=$(sed -n 1p "$TMP/cert-paths")
KEY=$(sed -n 2p "$TMP/cert-paths")
[ -n "$CERT" ] && [ -n "$KEY" ] || die "$SITE 에서 $DOMAIN 의 인증서 경로를 찾지 못했습니다."
echo "인증서 경로: $CERT"
sed -E \
  -e "s#^([[:space:]]*ssl_certificate[[:space:]]+)[^;]+;#\1$CERT;#" \
  -e "s#^([[:space:]]*ssl_certificate_key[[:space:]]+)[^;]+;#\1$KEY;#" \
  deploy/nginx-computingcommons.conf | tr -d '\r' > "$TMP/site.conf"
tr -d '\r' < deploy/nginx-security-headers.conf > "$TMP/headers.conf"

# ---------------------------------------------------------------- 1. 앱
step "앱 빌드 및 재시작"
npm ci
npm run build
npx pm2 restart computingcommons

# ---------------------------------------------------------------- 2. nginx
step "nginx 모듈 설치"
sudo apt-get update
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y libnginx-mod-http-headers-more-filter

step "nginx 설정 교체"
BACKUP="$HOME/computingcommons-nginx-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"
sudo cat "$SITE" > "$BACKUP/computingcommons"
sudo cat "$SNIPPET" > "$BACKUP/computingcommons-headers.conf"
echo "백업: $BACKUP"

# cp 는 sites-enabled 의 심볼릭 링크를 유지하고 링크가 가리키는 파일의 내용만 바꾼다.
restore() {
  echo "백업으로 되돌립니다."
  sudo cp "$BACKUP/computingcommons" "$SITE"
  sudo cp "$BACKUP/computingcommons-headers.conf" "$SNIPPET"
}
if ! { sudo cp "$TMP/site.conf" "$SITE" && sudo cp "$TMP/headers.conf" "$SNIPPET" && sudo nginx -t; }; then
  restore
  die "nginx 설정 검사에 실패했습니다. 실행 중인 nginx 는 건드리지 않았습니다."
fi
if ! sudo systemctl restart nginx; then
  restore
  sudo systemctl restart nginx || echo "이전 설정으로도 nginx 가 시작되지 않습니다: sudo systemctl status nginx" >&2
  die "nginx 재시작에 실패했습니다."
fi

# ---------------------------------------------------------------- 3. 인증서
step "인증서 키 확인"
is_rsa() {
  local text
  text=$(sudo openssl x509 -in "$CERT" -noout -text) || return 1
  grep -q 'Public Key Algorithm: rsaEncryption' <<< "$text"
}
if is_rsa; then
  echo "이미 RSA 인증서입니다. 재발급을 건너뜁니다."
elif [[ "$(sudo readlink -f "$CERT")" != /etc/letsencrypt/* ]]; then
  # 재발급해도 nginx 가 쓰는 파일이 바뀌지 않으므로, 발급 횟수만 쓰지 않도록 건너뛴다.
  echo "nginx 가 쓰는 $CERT 는 certbot 이 관리하는 파일이 아니어서 재발급하지 않았습니다." >&2
  echo "$SITE 의 인증서 경로를 /etc/letsencrypt/live/$DOMAIN/ 으로 바꾼 뒤 다시 실행하세요." >&2
elif sudo certbot renew --cert-name "$DOMAIN" --key-type rsa --rsa-key-size 2048 --force-renewal; then
  sudo systemctl reload nginx
  is_rsa || echo "재발급 후에도 $CERT 가 RSA 가 아닙니다." >&2
else
  echo "인증서 재발급에 실패했습니다. 위 certbot 메시지를 확인하세요." >&2
fi

# ---------------------------------------------------------------- 4. 확인
step "실제 주소 확인 (https://$DOMAIN)"
sleep 3
FAILED=0
pass() { echo "[통과] $*"; }
fail() { echo "[실패] $*"; FAILED=1; }

for path in / /donate /thanks; do
  # 앱이 막 재시작된 직후일 수 있으므로 502 등은 잠시 재시도한다.
  code=$(curl -sS --max-time 20 --retry 5 --retry-delay 2 --retry-connrefused \
    -D "$TMP/headers" -o /dev/null -w '%{http_code}' "https://$DOMAIN$path") || true
  if [ "$code" != 200 ]; then
    fail "$path 응답 200 (받은 값: ${code:-없음})"
    continue
  fi
  pass "$path 응답 200"

  csp=$(grep -i '^content-security-policy:' "$TMP/headers" || true)
  if [ -z "$csp" ]; then
    fail "$path CSP 헤더가 없음"
  elif grep -qi 'unsafe-' <<< "$csp"; then
    fail "$path CSP 에 unsafe- 가 있음: $csp"
  else
    pass "$path CSP 에 unsafe- 없음"
  fi

  server=$(grep -i '^server:' "$TMP/headers" || true)
  if [ -n "$server" ]; then
    fail "$path Server 헤더가 있음: ${server%$'\r'}"
  else
    pass "$path Server 헤더 없음"
  fi
done

# 서버가 보내는 인증서 체인 전체의 키 길이
timeout 20 openssl s_client -connect "$DOMAIN:443" -servername "$DOMAIN" -showcerts \
  < /dev/null > "$TMP/chain" 2> /dev/null || true
awk -v dir="$TMP" '
  /-----BEGIN CERTIFICATE-----/ { n++; on = 1 }
  on { print > (dir "/cert-" n ".pem") }
  /-----END CERTIFICATE-----/ { on = 0 }
' "$TMP/chain"
count=0
for pem in "$TMP"/cert-*.pem; do
  [ -f "$pem" ] || continue
  count=$((count + 1))
  subject=$(openssl x509 -in "$pem" -noout -subject || true)
  bits=$(openssl x509 -in "$pem" -noout -text | sed -nE 's/.*Public-Key: \(([0-9]+) bit.*/\1/p' || true)
  if [ "${bits:-0}" -ge "$MIN_BITS" ]; then
    pass "인증서 $count 키 ${bits}비트 ($subject)"
  else
    fail "인증서 $count 키 ${bits:-?}비트, ${MIN_BITS}비트 이상이어야 함 ($subject)"
  fi
done
[ "$count" -gt 0 ] || fail "인증서를 받지 못함"

if [ "$FAILED" -ne 0 ]; then
  printf '\n실패한 항목이 있습니다. nginx 설정 백업: %s\n' "$BACKUP"
  exit 1
fi
printf '\n모든 항목을 통과했습니다.\n'
