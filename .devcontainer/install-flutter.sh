#!/usr/bin/env bash
set -euo pipefail

readonly version=3.50.0
readonly revision=ab2912035e160d9cad6306df307576da6128ebdb
readonly sha256=6ea2d806fd57269ae783e6788e2a81fc26eaad782f1e0d0ff38623bb765ff9f5
readonly sdk_root="${1:?Usage: install-flutter.sh SDK_ROOT}"
readonly sdk_dir="$sdk_root/flutter"

if [[ -e "$sdk_dir" || -L "$sdk_dir" ]]; then
  if [[ -x "$sdk_dir/bin/flutter" && "$(git -C "$sdk_dir" rev-parse HEAD)" == "$revision" ]]; then
    printf 'Flutter %s is already installed at %s\n' "$version" "$sdk_dir"
    exit 0
  fi
  printf 'Unexpected SDK at %s. Rebuild into a clean directory.\n' "$sdk_dir" >&2
  exit 1
fi

if [[ "$(uname -m)" != x86_64 ]]; then
  printf 'This dev container pins the Linux x64 Flutter SDK.\n' >&2
  exit 1
fi

mkdir -p "$sdk_root"
staging=$(mktemp -d "$sdk_root/.flutter-install.XXXXXXXX")
trap 'rm -rf -- "$staging"' EXIT
archive="$staging/flutter.tar.xz"
url="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${version}-stable.tar.xz"

curl --fail --show-error --silent --location --retry 3 "$url" --output "$archive"
printf '%s  %s\n' "$sha256" "$archive" | sha256sum --check
tar --extract --xz --no-same-owner --file "$archive" --directory "$staging"
test "$(git -C "$staging/flutter" rev-parse HEAD)" = "$revision"
mv -T "$staging/flutter" "$sdk_dir"
