#!/bin/sh
# Makes the release with the libraries and the sources they were built from, when it is not there yet.
# .github/workflows/libraries.yml runs this on main. It needs gh. Usage: scripts/publish-ffmpeg.sh <artifacts>
# Afterwards the hashes that it shows go into arti.json, together with the addresses.
set -eu
ARTIFACTS=$(cd "$1" && pwd)
cd "$(dirname "$0")/.."
# Another build of the same version gets the next number. What is in a release never changes.
RELEASE=ffmpeg-9.1-1
COMMIT=$(sed -n 's/.*FFMPEG_COMMIT=\([0-9a-f]*\)$/\1/p' scripts/build-ffmpeg.sh)
TAG=$(sed -n 's/^FFMPEG_TAG=\([^ ]*\) .*/\1/p' scripts/build-ffmpeg.sh)

if gh release view "$RELEASE" --repo "$GITHUB_REPOSITORY" > /dev/null 2>&1; then
  echo "$RELEASE is there already. A new build needs a new name in this script."
  exit 0
fi
mkdir -p build/release
for PLATFORM in macos-arm64 macos-x64 linux64 win64; do
  cp "$ARTIFACTS/$PLATFORM/$PLATFORM.tar.gz" build/release/
done

# The LGPL asks for the complete source, with the scripts that control the build.
git -c advice.detachedHead=false clone -q --depth 1 --branch "$TAG" https://github.com/FFmpeg/FFmpeg build/release-source
[ "$(git -C build/release-source rev-parse HEAD)" = "$COMMIT" ] || { echo "$TAG is another commit." >&2; exit 1; }
git -C build/release-source archive --prefix="ffmpeg-${TAG#n}/" -o "$PWD/build/release/source.tar" HEAD
git archive --prefix=arti-ffmpeg/ -o build/release/scripts.tar HEAD scripts .github/workflows/libraries.yml
tar --concatenate --file=build/release/source.tar build/release/scripts.tar
gzip -9 < build/release/source.tar > "build/release/ffmpeg-${TAG#n}-source.tar.gz"

{
  cat scripts/ffmpeg-release.md
  printf '\n```text\n'
  cat "$ARTIFACTS"/*/*.hash
  printf '```\n'
} > build/release/notes.md
gh release create "$RELEASE" build/release/*.tar.gz --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --latest=false \
  --title "FFmpeg ${TAG#n}" --notes-file build/release/notes.md
cat build/release/notes.md >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
