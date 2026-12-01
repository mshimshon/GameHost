#!/bin/bash
set -euo pipefail

VERSION="${VERSION_NEXT:-}"
VERSION_NS="${VERSION_NOSUFFIX:-}"
if [ -z "$VERSION_NS" ]; then
    VERSION_NS="$VERSION" # IF NOT PREVIEW SAY THE VERSION NO SUFFIX, IF PREVIEW YOU GET A x.x.x HERE
fi
MAJOR="${VERSION_NS%%.*}"
MAJOR_ZERO_ZERO="${MAJOR}.0.0" # FOR .NET PROJECT ASSEMBLY VERSION.

BRANCH="${BRANCH:-}"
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

dotnet pack "./src/GameHost.Keys/GameHost.Keys.csproj" -o "$OUT" \
  /p:InformationalVersion=$VERSION \
  /p:Version=$VERSION \
  /p:FileVersion=$VERSION_NS \
  /p:AssemblyVersion=$MAJOR_ZERO_ZERO

dotnet publish "$PLUGIN" -r linux-x64 -c Release -o "$TARGET_BUILD_DIR" \
  /p:InformationalVersion=$VERSION \
  /p:Version=$VERSION \
  /p:FileVersion=$VERSION_NS \
  /p:AssemblyVersion=$MAJOR_ZERO_ZERO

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

