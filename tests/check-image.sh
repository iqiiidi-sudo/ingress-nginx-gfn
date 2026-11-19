#!/usr/bin/env bash
set -euo pipefail
runtime=${CONTAINER_RUNTIME:-docker}
official=$1
candidate=$2
expected=$3
run() { "$runtime" run --rm -i --network=none --entrypoint /bin/sh "$@"; }
metadata() {
  "$runtime" image inspect --format '{{json .Config.User}} {{json .Config.Entrypoint}} {{json .Config.Cmd}}' "$1"
}
binaries() {
  run "$1" -ec 'id -u; sha256sum /nginx-ingress-controller /dbg /wait-shutdown'
}
config() {
  run "$1" -ec 'nginx -V 2>&1' | sed -n '/^configure arguments:/ { s|/root/\.hunter/_Base/[^ ]*|/root/.hunter/BUILD_PATH|g; s/ /\n/g; p; }'
}
same() {
  if [[ $2 != "$3" ]]; then
    printf 'FAIL %s\n' "$1" >&2
    diff <(printf '%s\n' "$2") <(printf '%s\n' "$3") >&2 || :
    exit 1
  fi
  printf 'ok %s\n' "$1"
}
same metadata "$(metadata "$official")" "$(metadata "$candidate")"
actual_binaries=$(binaries "$candidate")
same binaries "$(binaries "$official")" "$actual_binaries"
same uid 101 "${actual_binaries%%$'\n'*}"
same version "nginx version: nginx/$expected" "$(run "$candidate" -ec 'nginx -v 2>&1')"
actual_config=$(config "$candidate")
[[ -n $actual_config ]] || { printf 'FAIL empty configure arguments\n' >&2; exit 1; }
same configure "$(config "$official")" "$actual_config"
run "$candidate" -es <<'SH'
  set -eu
  for file in /usr/local/nginx/sbin/nginx /etc/nginx/modules/*.so; do
    [ -f "$file" ] || continue
    ldd "$file" > /tmp/dependencies 2>&1 || :
    if grep -E 'Error loading shared library|=> not found' /tmp/dependencies; then
      echo "FAIL libraries $file" >&2
      exit 1
    fi
  done
  nginx -t
SH
printf 'ok libraries and nginx -t\n'
