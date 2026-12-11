#!/usr/bin/env bash
set -euo pipefail

RELEASE_CERT_SHA256=037f9f82a780ccd6af6e7bb349ec1c81b444925ecdace3b0b2f6bb43daea2a96

cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
if [ -z "$VERSION" ]; then
  echo "no version in pubspec.yaml" >&2
  exit 1
fi
SDK=${ANDROID_HOME:-$(sed -n 's/^sdk.dir=//p' android/local.properties 2>/dev/null || true)}
APKSIGNER=$(ls -d "$SDK"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1 || true)
if [ -z "$APKSIGNER" ]; then
  echo "apksigner not found under \$ANDROID_HOME/build-tools" >&2
  exit 1
fi

OUT=build/release
mkdir -p "$OUT"

build() {
  local platforms=$1 symbols=$2 apk=$3 abis=$4
  flutter build apk --release --target-platform "$platforms" \
    --split-debug-info="release-symbols/$VERSION/$symbols"
  cp build/app/outputs/flutter-apk/app-release.apk "$apk"
  local found
  found=$(unzip -Z1 "$apk" | sed -n 's|^lib/\([^/]*\)/.*|\1|p' | sort -u | xargs)
  if [ "$found" != "$abis" ]; then
    echo "$apk has native code for [$found], expected [$abis]" >&2
    exit 1
  fi
  local digest
  digest=$("$APKSIGNER" verify --print-certs "$apk" 2>/dev/null |
    sed -n 's/^.*[Ss]igner.*certificate SHA-256 digest: //p' | head -1 || true)
  if [ "$digest" != "$RELEASE_CERT_SHA256" ]; then
    echo "$apk is not signed with the 1.2.0 key: it would not install over 1.2.0" >&2
    exit 1
  fi
  echo "$apk $(wc -c <"$apk" | tr -d ' ') bytes"
}

build android-arm,android-arm64 default "$OUT/al-furqan-$VERSION.apk" "arm64-v8a armeabi-v7a"
build android-arm64 arm64 "$OUT/al-furqan-$VERSION-arm64.apk" "arm64-v8a"

echo "Attach release-symbols/$VERSION/ to the GitHub release; keep it for flutter symbolize."
