#!/bin/bash
set -euo pipefail

VERSION_NEXT="${VERSION_NEXT:-}"
VERSION_NEXT_PREVIEW="${VERSION_NEXT_PREVIEW:-}"
BRANCH="${BRANCH:-}"

if [ "$BRANCH" = "main-dev" ]; then
  if [ -z "$VERSION_NEXT_PREVIEW" ]; then
    echo "::error::main-dev build but VERSION_NEXT_PREVIEW is empty" >&2
    exit 1
  fi
  VERSION="$VERSION_NEXT_PREVIEW"
else
  if [ -z "$VERSION_NEXT" ]; then
    echo "::error::VERSION_NEXT is empty" >&2
    exit 1
  fi
  VERSION="$VERSION_NEXT"
fi

echo "Releasing version: $VERSION"
OUT="/tmp/artifacts/output";
BUILD="/tmp/artifacts/build";
mkdir -p "$OUT"
mkdir -p "$BUILD"

PLUGIN="./src/GameHost/GameHost.csproj"
FILE_NAME=$(basename "$PLUGIN")
PROJECT_NAME="${FILE_NAME%.csproj}"

TARGET_BUILD_DIR="/tmp/artifacts/plugins_build/$PROJECT_NAME"
mkdir -p "$TARGET_BUILD_DIR"

dotnet publish "$PLUGIN" -r linux-x64 -c Release -o "$TARGET_BUILD_DIR" \
  /p:InformationalVersion=$VERSION \
  /p:Version=$VERSION \
  /p:FileVersion=$VERSION_NEXT \
  /p:AssemblyVersion=$VERSION_NEXT

lpkg-cli pack \
  --input "$TARGET_BUILD_DIR" \
  --output "/tmp/artifacts/output" \
  --version "$VERSION"

EXPECTED_PKG="/tmp/artifacts/output/${PROJECT_NAME}.${VERSION}.lpkg"

if [ ! -s "$EXPECTED_PKG" ]; then
  ls -R /tmp/artifacts/output
  echo "❌ Error: Packed file for ${PROJECT_NAME} version ${VERSION} was not generated or is empty!"
  exit 1
else
  echo "✅ Verified: $(basename "$EXPECTED_PKG") exists and is valid."
fi
