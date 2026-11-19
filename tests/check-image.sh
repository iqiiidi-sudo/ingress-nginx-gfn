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
  run "$1" -ec 'nginx -V 2>&1' | sed -n '/^configure arguments:/ { s|/root/\.hunter/_Base/[^ ]*|/root/.hunter/BUILD_PATH|g; p; }'
}
expected_metadata=$(metadata "$official")
actual_metadata=$(metadata "$candidate")
[[ $actual_metadata == "$expected_metadata" ]]
expected_binaries=$(binaries "$official")
actual_binaries=$(binaries "$candidate")
[[ $actual_binaries == "$expected_binaries" && ${actual_binaries%%$'\n'*} == 101 ]]
[[ $(run "$candidate" -ec 'nginx -v 2>&1') == "nginx version: nginx/$expected" ]]
expected_config=$(config "$official")
actual_config=$(config "$candidate")
[[ -n $actual_config && $actual_config == "$expected_config" ]]
run "$candidate" -es <<'SH'
  set -eu
  for file in /usr/local/nginx/sbin/nginx /etc/nginx/modules/*.so; do
    [ -f "$file" ] || continue
    ldd "$file" > /tmp/dependencies 2>&1 || :
    if grep -E 'Error loading shared library|=> not found' /tmp/dependencies; then exit 1; fi
  done
  nginx -t
SH
