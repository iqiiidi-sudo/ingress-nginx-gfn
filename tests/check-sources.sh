#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for version in v1.7.1 v1.9.5 v1.13.2; do
  test -s "$version/UPSTREAM" || { echo "Missing upstream metadata: $version" >&2; exit 1; }
  for key in TAG COMMIT OFFICIAL NGINX ROOTFS NGINX_BASE; do
    grep -q "^$key=." "$version/UPSTREAM" || { echo "Missing $key in $version/UPSTREAM" >&2; exit 1; }
  done
  mapfile -t patches < <(find "$version/patches-gfn" -name 'zz-gfn-*.patch' -type f | LC_ALL=C sort)
  test "${#patches[@]}" -eq 5
  for i in "${!patches[@]}"; do
    [[ ${patches[i]##*/} == "zz-gfn-0$((i+1))-"* ]]
    git apply --stat "${patches[i]}" >/dev/null
  done
  test -x "$version/nginx/build.sh"
  test -s "$version/controller/Dockerfile"
done
