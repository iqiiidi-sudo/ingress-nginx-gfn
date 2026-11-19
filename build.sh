#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
version=${1:?controller version required}
case "$version" in
  v1.7.1|v1.9.5|v1.13.2) ;;
  *) printf 'Unsupported controller version: %s\n' "$version" >&2; exit 2 ;;
esac
runtime=${CONTAINER_RUNTIME:-docker}
export CONTAINER_RUNTIME="$runtime"
repository=${IMAGE_REPOSITORY:-localhost/ingress-nginx-gfn}
repository=${repository,,}
source=https://github.com/${GITHUB_REPOSITORY:-iqiiidi-sudo/ingress-nginx-gfn}
read -r -a build_flags <<< "${BASE_BUILD_FLAGS:-}"
OFFICIAL=$(sed -n 's/^OFFICIAL=//p' "$version/UPSTREAM")
COMMIT=$(sed -n 's/^COMMIT=//p' "$version/UPSTREAM")
NGINX=$(sed -n 's/^NGINX=//p' "$version/UPSTREAM")
base="$repository/nginx:$version-gfn1"
controller="$repository/controller:$version-gfn1"
context=$(mktemp -d)
trap 'rm -rf -- "$context"' EXIT
mkdir "$context/nginx"
cp -a "$version/nginx/." "$context/nginx/"
cp "$version"/patches-gfn/*.patch "$context/nginx/patches/"
BUILDKIT_PROGRESS=plain "$runtime" build "${build_flags[@]}" --no-cache --platform linux/amd64 \
  --label "org.opencontainers.image.source=$source" -t "$base" "$context/nginx" 2>&1 | tee "$context/build.log"
if grep -Fq 'log limit' "$context/build.log"; then
  printf 'Build log was clipped; patch lines cannot be verified\n' >&2
  exit 1
fi
for patch in "$version"/patches-gfn/*.patch; do
  if ! grep -Fq "Patch: ${patch##*/}" "$context/build.log"; then
    printf 'No build log entry for %s; rebuild with --no-cache\n' "$patch" >&2
    exit 1
  fi
done
"$runtime" pull --platform linux/amd64 "$OFFICIAL"
"$runtime" build --platform linux/amd64 --build-arg "BASE_IMAGE=$base" \
  --build-arg "VERSION=$version" --build-arg "COMMIT_SHA=$COMMIT" \
  -t "$controller" "$version/controller"
bash tests/check-image.sh "$OFFICIAL" "$controller" "$NGINX"
