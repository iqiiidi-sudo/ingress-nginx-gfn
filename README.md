# ingress-nginx security backports

Unofficial Linux amd64 builds for ingress-nginx controller v1.7.1, v1.9.5 and v1.13.2. Each build uses upstream controller binaries and rebuilds NGINX and its modules together from the upstream build tree of the NGINX base image that the official controller image was built on. `UPSTREAM` in each version directory records that tree (`ROOTFS`) and base image (`NGINX_BASE`); for v1.7.1 and v1.9.5 it is older than the controller release tag. These backports do not make the retired ingress-nginx project supported again or address unrelated vulnerabilities.

| Advisory | NGINX stable-1.30 fixes |
| --- | --- |
| CVE-2026-123007 | [b89c4100bf](https://github.com/nginx/nginx/commit/b89c4100bf6762a45e4a6463eaf4b70368277c94) |
| CVE-2026-123633 | [0c87dd1db4](https://github.com/nginx/nginx/commit/0c87dd1db413e440a4e3ef7ee8acc518509e8809) |
| CVE-2026-118899 | [1b723277aa](https://github.com/nginx/nginx/commit/1b723277aa556ba4c6e40cc8f0f0b465e29c0a13) |
| CVE-2026-123634 | [7426c29f14](https://github.com/nginx/nginx/commit/7426c29f140c330dd6c6cdfeb2943be1978c69e0), [338f6231e3](https://github.com/nginx/nginx/commit/338f6231e347c17a07c381802b1bc3c20c55b529) |

Build with `bash build.sh <controller-version>`. GitHub Actions reports the published controller digest after the image compatibility checks. Use the digest rather than the tag when pulling an image. The NGINX version string is unchanged, so scanners that use only the version string can still report backported issues.
