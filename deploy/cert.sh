#!/usr/bin/env bash
# 학교 인증서를 기본으로 쓰고, 만료가 가까우면 Let's Encrypt(certbot 자동 갱신) 인증서로 넘어가게 한다.
# 서버 콘솔이 한글을 표시하지 못하므로 화면 출력은 영어로 둔다.
#
#   sudo bash deploy/cert.sh install           다운로드 주소를 물어본 뒤 설치
#   sudo bash deploy/cert.sh install FILE.zip  서버에 이미 있는 zip(또는 압축을 푼 폴더)으로 설치
#   sudo cert.sh status                        지금 쓰는 인증서와 만료일
#   sudo cert.sh auto                          만료 확인 (매일 타이머가 실행)
#   sudo cert.sh backup                        지금 바로 Let's Encrypt 로 전환
#   sudo cert.sh school                        다시 학교 인증서로 전환
#
# 인증서, 개인키, 비밀번호, 다운로드 주소는 절대 저장소에 올리지 않는다.
set -euo pipefail
umask 077

DOMAIN=computingcommons.snu.ac.kr
SSL_DIR=/etc/ssl/computingcommons          # nginx 가 읽는 fullchain.pem, privkey.pem 자리
SCHOOL_DIR=$SSL_DIR/school                 # 실제 폴더 school-날짜-시각 을 가리키는 링크
LE_DIR=/etc/letsencrypt/live/$DOMAIN
SAVED=$SSL_DIR/last-download.zip           # 설치에 실패하면 주소를 다시 치지 않도록 남기고, 성공하면 지운다
SELF=/usr/local/sbin/cert.sh
UNIT_DIR=/etc/systemd/system
SWITCH_DAYS=7                              # 학교 인증서가 이만큼 남으면 예비로 전환
MIN_BITS=2048

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

die() { printf 'STOP: %s\n' "$*" >&2; exit 1; }
step() { printf '\n== %s\n' "$*"; }
ends() { openssl x509 -in "$1" -noout -enddate | cut -d= -f2; }
pub_of_cert() { openssl x509 -in "$1" -noout -pubkey 2>/dev/null; }
pub_of_key() { openssl pkey -in "$1" -pubout -passin pass: 2>/dev/null; }

# usable DIR DAYS: DIR 의 인증서가 도메인과 맞고, 개인키와 짝이 맞고, DAYS 일 넘게 남았는가
usable() {
  [ -s "$1/fullchain.pem" ] && [ -s "$1/privkey.pem" ] || return 1
  openssl x509 -in "$1/fullchain.pem" -noout -checkend $(($2 * 86400)) > /dev/null 2>&1 || return 1
  openssl x509 -in "$1/fullchain.pem" -noout -checkhost "$DOMAIN" 2>/dev/null | grep -q 'does match' || return 1
  local pub
  pub=$(pub_of_cert "$1/fullchain.pem") || return 1
  [ -n "$pub" ] && [ "$pub" = "$(pub_of_key "$1/privkey.pem")" ]
}

current() {
  case "$(readlink "$SSL_DIR/fullchain.pem" || true)" in
    "$SCHOOL_DIR"-*) echo school ;;
    "$LE_DIR"/*) echo backup ;;
    *) echo other ;;
  esac
}

point() { # 링크를 한 번에 바꿔치기해서 파일이 없는 순간이 생기지 않게 한다.
  ln -sfn "$1" "$2.new"
  mv -Tf "$2.new" "$2"
}

# switch_to DIR: 링크를 바꾸고 nginx 를 검사한다. 실패하면 원래 링크로 되돌린다.
switch_to() {
  local old_cert old_key
  old_cert=$(readlink "$SSL_DIR/fullchain.pem") || die "$SSL_DIR/fullchain.pem is not a link"
  old_key=$(readlink "$SSL_DIR/privkey.pem") || die "$SSL_DIR/privkey.pem is not a link"
  point "$1/fullchain.pem" "$SSL_DIR/fullchain.pem"
  point "$1/privkey.pem" "$SSL_DIR/privkey.pem"
  if ! { nginx -t 2> "$TMP/nginx" && systemctl reload nginx; }; then
    cat "$TMP/nginx" >&2
    point "$old_cert" "$SSL_DIR/fullchain.pem"
    point "$old_key" "$SSL_DIR/privkey.pem"
    systemctl reload nginx || true
    die "nginx rejected the new certificate. Restored the old one."
  fi
}

# 지금 443 으로 실제 나가는 인증서가 $SSL_DIR 의 것인지 확인
verify_live() {
  local want got i
  want=$(openssl x509 -in "$SSL_DIR/fullchain.pem" -noout -fingerprint -sha256)
  for i in 1 2 3 4 5; do
    sleep 1
    timeout 10 openssl s_client -connect 127.0.0.1:443 -servername "$DOMAIN" \
      < /dev/null > "$TMP/live" 2> /dev/null || true
    got=$(openssl x509 -in "$TMP/live" -noout -fingerprint -sha256 2> /dev/null || true)
    [ "$want" = "$got" ] && return 0
  done
  return 1
}

# nginx 가 $SSL_DIR 의 두 파일을 읽고, 두 파일이 링크인지 확인. 일반 파일이면 보관 후 링크로 바꾼다.
check_layout() {
  nginx -T 2> /dev/null > "$TMP/nginx-all" || die "nginx config test fails already. Run: sudo nginx -t"
  grep -Eq "^[[:space:]]*ssl_certificate[[:space:]]+$SSL_DIR/fullchain.pem;" "$TMP/nginx-all" \
    && grep -Eq "^[[:space:]]*ssl_certificate_key[[:space:]]+$SSL_DIR/privkey.pem;" "$TMP/nginx-all" \
    || die "nginx does not read $SSL_DIR. Run: sudo nginx -T | grep ssl_certificate"
  if grep -E '^[[:space:]]*ssl_certificate(_key)?[[:space:]]' "$TMP/nginx-all" | grep -vq "$SSL_DIR/"; then
    die "nginx also reads other certificate files. Run: sudo nginx -T | grep ssl_certificate"
  fi
  local f
  for f in fullchain privkey; do
    if [ ! -L "$SSL_DIR/$f.pem" ]; then
      mkdir -p "$SSL_DIR/previous"
      cp -p "$SSL_DIR/$f.pem" "$SSL_DIR/previous/$f.pem"
      point "$SSL_DIR/previous/$f.pem" "$SSL_DIR/$f.pem"
    fi
  done
}

need_7z() {
  Z=$(command -v 7z || command -v 7zz || true)
  [ -z "$Z" ] || return 0
  step "Installing 7z"
  (umask 022; apt-get update -qq; apt-get install -y -qq p7zip-full || apt-get install -y -qq 7zip)
  Z=$(command -v 7z || command -v 7zz) || die "7z is missing"
}

unzip_with() { # unzip_with ZIP DIR PASSWORD. 암호가 없는 zip 은 PASSWORD 와 상관없이 풀린다.
  rm -rf "$2"
  mkdir -p "$2"
  # 비밀번호가 잠깐 ps 에 보이지만 이 서버에는 관리자 계정만 있다.
  "$Z" x -y -p"$3" -o"$2" "$1" > "$TMP/unzip" 2>&1 < /dev/null && return 0
  rm -rf "$2"
  return 1
}
unzip_keypw() { unzip_with "$1" "$2" "$KEYPW"; }

unpack() { # unpack SOURCE -> $TMP/files
  local pw='' try ok='' inner depth
  if [ -d "$1" ]; then
    mkdir -p "$TMP/files"
    cp -r "$1/." "$TMP/files/"
  else
    [ -f "$1" ] || die "File not found: $1"
    [ "$(head -c 2 "$1")" = PK ] || die "This is not a zip file. The address may be wrong or needs a browser."
    need_7z
    for try in 1 2 3; do
      read -rsp "Zip password (6 digits, hidden): " pw; echo
      if unzip_with "$1" "$TMP/files" "$pw"; then ok=1; break; fi
      echo "Could not open it. Check the password."
    done
    [ -n "$ok" ] || die "Zip was not opened."
  fi
  # 유서트 zip 안에는 pem, crt, pfx, jks 별로 zip 이 또 들어 있다. (jks 는 nginx 에서 쓰지 않는다)
  for depth in 1 2 3; do
    while IFS= read -r -d '' inner <&3; do
      need_7z
      unzip_with "$inner" "$inner.d" "$pw" \
        || with_password "$(basename "$inner")" unzip_keypw "$inner" "$inner.d" \
        || echo "Skipped: $(basename "$inner")"
      mv "$inner" "$inner.done"
    done 3< <(find "$TMP/files" -type f -iname '*.zip' ! -iname '*jks*' -print0)
  done
}

# 폴더 안의 파일 이름에 기대지 않고 PEM 조각을 모두 모아, 도메인에 맞는 인증서와 그 짝인 개인키를 찾는다.
collect() {
  mkdir -p "$TMP/certs" "$TMP/keys"
  find "$TMP/files" -type f -size -200k ! -iname '*.pfx' ! -iname '*.p12' ! -iname '*.jks' ! -iname '*.zip' ! -iname '*.done' -print0 > "$TMP/list"
  local f n=0
  while IFS= read -r -d '' f; do
    n=$((n + 1))
    tr -d '\r' < "$f" 2> /dev/null | LC_ALL=C awk -v c="$TMP/certs/$n" -v k="$TMP/keys/$n" '
      /-----BEGIN (TRUSTED )?CERTIFICATE-----/ { out = c "-" (++i) ".pem"; on = 1 }
      /-----BEGIN ([A-Z]+ )*PRIVATE KEY-----/ { out = k "-" (++i) ".pem"; on = 1 }
      on { print > out }
      /-----END / { if (on) close(out); on = 0 }' || true
    # DER 형식 인증서
    if ! LC_ALL=C grep -aq -- '-----BEGIN' "$f"; then
      openssl x509 -inform DER -passin pass: -in "$f" -out "$TMP/certs/$n-der.pem" < /dev/null 2> /dev/null || rm -f "$TMP/certs/$n-der.pem"
    fi
  done < "$TMP/list"
}

# 인증서 비밀번호(KEYPW)가 필요한 명령을 실행한다. 화면에 안 보여 잘못 치기 쉬우므로 세 번까지 다시 묻는다.
with_password() { # with_password NAME COMMAND...
  local name=$1 try
  shift
  if [ -n "${KEYPW+x}" ] && "$@"; then return 0; fi
  for try in 1 2 3; do
    read -rsp "Certificate password for $name (hidden): " KEYPW; echo
    export KEYPW
    if "$@"; then return 0; fi
    echo "Could not open it. Check the password."
  done
  unset KEYPW
  return 1
}

open_key() { # 오래된 암호 방식으로 잠긴 키는 legacy 모듈이 있어야 열린다.
  openssl pkey -in "$1" -passin env:KEYPW -out "$1.plain" 2> /dev/null \
    || openssl pkey -provider legacy -provider default -in "$1" -passin env:KEYPW -out "$1.plain" 2> /dev/null
}

open_pfx() {
  openssl pkcs12 -in "$1" -passin env:KEYPW -nodes -out "$1.pem" 2> /dev/null \
    || openssl pkcs12 -legacy -in "$1" -passin env:KEYPW -nodes -out "$1.pem" 2> /dev/null
}

pick_key() { # pick_key LEAF -> $TMP/new/privkey.pem
  local want k
  want=$(pub_of_cert "$1")
  for k in "$TMP"/keys/*.pem; do
    [ -f "$k" ] || continue
    if grep -q ENCRYPTED "$k"; then
      with_password "the private key" open_key "$k" || continue
      k=$k.plain
    fi
    if [ "$(pub_of_key "$k")" = "$want" ]; then
      openssl pkey -in "$k" -out "$TMP/new/privkey.pem"
      return 0
    fi
  done
  return 1
}

pick_leaf() { # 도메인에 맞는 서버 인증서 중 만료가 가장 늦은 것
  local c best='' best_end=0 end
  for c in "$TMP"/certs/*.pem; do
    [ -f "$c" ] || continue
    openssl x509 -in "$c" -noout -checkhost "$DOMAIN" 2> /dev/null | grep -q 'does match' || continue
    end=$(date -d "$(ends "$c")" +%s)
    if [ "$end" -gt "$best_end" ]; then best=$c; best_end=$end; fi
  done
  [ -n "$best" ] && cp "$best" "$TMP/leaf.pem"
}

from_pfx() { # PEM 이 없을 때 .pfx/.p12 에서 꺼낸다.
  local p
  while IFS= read -r -d '' p <&3; do   # 비밀번호 입력(표준 입력)과 섞이지 않게 3번으로 읽는다
    with_password "$(basename "$p")" open_pfx "$p" || continue
    collect
    return 0
  done 3< <(find "$TMP/files" -type f \( -iname '*.pfx' -o -iname '*.p12' \) -print0)
  return 1
}

build_chain() { # 서버 인증서 → 중간 인증서 순으로 잇는다. 스스로 서명한 루트는 넣지 않는다.
  cp "$TMP/leaf.pem" "$TMP/new/fullchain.pem"
  local cur=$TMP/leaf.pem next c depth
  for depth in 1 2 3 4; do
    next=''
    for c in "$TMP"/certs/*.pem; do
      [ -f "$c" ] || continue
      [ "$(openssl x509 -in "$c" -noout -subject_hash 2> /dev/null)" = "$(openssl x509 -in "$cur" -noout -issuer_hash)" ] || continue
      [ "$(openssl x509 -in "$c" -noout -subject_hash)" != "$(openssl x509 -in "$c" -noout -issuer_hash)" ] || continue
      openssl verify -partial_chain -trusted "$c" "$cur" > /dev/null 2>&1 || continue
      next=$c
      break
    done
    [ -n "$next" ] || break
    openssl x509 -in "$next" >> "$TMP/new/fullchain.pem"
    cur=$next
  done
}

check_new() {
  usable "$TMP/new" "$SWITCH_DAYS" || die "The new certificate is expired, too close to expiry, or does not match its key."
  local n i bits
  n=$(grep -c 'BEGIN CERTIFICATE' "$TMP/new/fullchain.pem")
  # 서버의 신뢰 목록으로 실제 브라우저처럼 검증한다. 중간 인증서가 빠졌으면 여기서 걸린다.
  openssl verify -untrusted "$TMP/new/fullchain.pem" "$TMP/new/fullchain.pem" > "$TMP/verify" 2>&1 \
    || { cat "$TMP/verify" >&2; die "Certificate chain is not trusted. The chain file may be missing."; }
  awk -v d="$TMP/chain-" '/-----BEGIN CERTIFICATE-----/ { n++ } n { print > (d n ".pem") }' "$TMP/new/fullchain.pem"
  for ((i = 1; i <= n; i++)); do
    bits=$(openssl x509 -in "$TMP/chain-$i.pem" -noout -text | sed -nE 's/.*Public-Key: \(([0-9]+) bit.*/\1/p')
    [ "${bits:-0}" -ge "$MIN_BITS" ] || die "Certificate $i key is ${bits:-?} bit. The school scan needs $MIN_BITS or more."
  done
  echo "OK: $n certificates, key matches, valid until $(ends "$TMP/new/fullchain.pem")"
}

install_timer() {
  [ "$(readlink -f "$0")" = "$SELF" ] || install -m 755 "$0" "$SELF"
  cat > "$UNIT_DIR/computingcommons-cert.service" << EOF
[Unit]
Description=Switch computingcommons to the backup certificate before the school one expires
After=network-online.target

[Service]
Type=oneshot
ExecStart=$SELF auto
EOF
  cat > "$UNIT_DIR/computingcommons-cert.timer" << 'EOF'
[Unit]
Description=Daily certificate check for computingcommons

[Timer]
OnCalendar=*-*-* 04:20:00
Persistent=true

[Install]
WantedBy=timers.target
EOF
  chmod 644 "$UNIT_DIR"/computingcommons-cert.{service,timer}
  systemctl daemon-reload
  systemctl enable --now computingcommons-cert.timer
}

check_backup() {
  local ok=1
  if ! usable "$LE_DIR" 0; then
    echo "[FAIL] backup certificate is missing or expired: $LE_DIR"
    return 1
  fi
  echo "[OK] backup certificate valid until $(ends "$LE_DIR/fullchain.pem")"
  if (umask 022; certbot renew --cert-name "$DOMAIN" --dry-run) > "$TMP/certbot" 2>&1; then
    echo "[OK] automatic renewal test"
  else
    tail -n 15 "$TMP/certbot"
    echo "[FAIL] automatic renewal test"
    ok=0
  fi
  if systemctl is-active --quiet certbot.timer || systemctl is-active --quiet snap.certbot.renew.timer; then
    echo "[OK] renewal timer is on"
  else
    echo "[FAIL] renewal timer is off"
    ok=0
  fi
  [ "$ok" = 1 ]
}

cmd_install() {
  local src=${1:-} url
  step "Checking nginx"
  check_layout
  echo "OK. In use now: $(current), valid until $(ends "$SSL_DIR/fullchain.pem")"

  if [ -z "$src" ]; then
    step "Download"
    [ ! -s "$SAVED" ] || echo "Press Enter without an address to use the last download."
    read -rp "Download address: " url
    if [ -z "$url" ] && [ -s "$SAVED" ]; then
      echo "Using the last download."
    else
      [[ "$url" == http* ]] || url="https://$url"
      [[ "$url" == https://* ]] || die "Address must start with https://"
      curl -fsSL --proto '=https' --max-time 60 -o "$TMP/cert.zip" "$url" || die "Download failed. Check the address."
      [ "$(head -c 2 "$TMP/cert.zip")" = PK ] || die "This is not a zip file. The address may be wrong or needs a browser."
      install -m 600 "$TMP/cert.zip" "$SAVED"
    fi
    src=$SAVED
  fi

  step "Reading the certificate"
  unpack "$src"
  mkdir -p "$TMP/new"
  collect
  if ! { pick_leaf && pick_key "$TMP/leaf.pem"; }; then
    { from_pfx && pick_leaf && pick_key "$TMP/leaf.pem"; } || {
      echo "Files inside:"; (cd "$TMP/files" && find . -type f)
      die "No certificate with a matching key for $DOMAIN (or wrong certificate password)."
    }
  fi
  build_chain
  check_new

  step "Installing"
  # 받을 때마다 새 폴더에 넣어, nginx 가 거부하면 예전 인증서가 그대로 남게 한다.
  local new_dir old_dir
  new_dir=$SCHOOL_DIR-$(date +%Y%m%d-%H%M%S)
  old_dir=$(readlink "$SCHOOL_DIR" || true)
  install -d -m 700 "$new_dir"
  install -m 600 "$TMP/new/fullchain.pem" "$TMP/new/privkey.pem" "$new_dir/"
  switch_to "$new_dir"
  point "$new_dir" "$SCHOOL_DIR"
  rm -f "$SAVED"
  # 새것과 바로 전 것만 남긴다.
  local d
  for d in "$SCHOOL_DIR"-*; do
    [ "$d" = "$new_dir" ] || [ "$d" = "$old_dir" ] || rm -rf "$d"
  done
  install_timer

  step "Result"
  local failed=0
  if verify_live; then
    echo "[OK] site now serves the school certificate, valid until $(ends "$SSL_DIR/fullchain.pem")"
  else
    echo "[FAIL] site does not serve the new certificate"; failed=1
  fi
  check_backup || failed=1
  systemctl is-active --quiet computingcommons-cert.timer \
    && echo "[OK] daily check is on (switches $SWITCH_DAYS days before expiry)" \
    || { echo "[FAIL] daily check is off"; failed=1; }
  if [ "$failed" = 0 ]; then echo; echo "ALL OK"; else echo; echo "SOME CHECKS FAILED"; exit 1; fi
}

cmd_auto() {
  [ "$(current)" = school ] || { echo "Not using the school certificate. Nothing to do."; return; }
  if usable "$SCHOOL_DIR" "$SWITCH_DAYS"; then
    echo "School certificate is fine, valid until $(ends "$SCHOOL_DIR/fullchain.pem")"
    return
  fi
  usable "$LE_DIR" 0 || die "School certificate is ending and the backup is not usable."
  switch_to "$LE_DIR"
  echo "Switched to the backup certificate, valid until $(ends "$LE_DIR/fullchain.pem")"
}

cmd_use() { # cmd_use DIR
  usable "$1" 0 || die "Not usable: $1"
  check_layout
  switch_to "$1"
  verify_live || die "nginx reloaded, but the site does not serve it yet."
  cmd_status
}

cmd_status() {
  echo "In use: $(current)"
  local d
  for d in "$SCHOOL_DIR" "$LE_DIR"; do
    [ -s "$d/fullchain.pem" ] && echo "$d: until $(ends "$d/fullchain.pem")" || echo "$d: none"
  done
}

[ "$(id -u)" = 0 ] || die "Run with sudo."
case "${1:-}" in
  install) cmd_install "${2:-}" ;;
  auto) cmd_auto ;;
  backup) cmd_use "$LE_DIR" ;;
  school) cmd_use "$(readlink "$SCHOOL_DIR" || echo "$SCHOOL_DIR")" ;;
  status) cmd_status ;;
  *) die "Usage: sudo bash deploy/cert.sh install | status | auto | backup | school" ;;
esac
