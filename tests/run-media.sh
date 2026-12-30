#!/bin/sh
# Compiles and runs the tests that need only Free Pascal and the libraries. Set FPC to the compiler.
# Usage: tests/run-media.sh [--system]
#   --system: the decoder of the operating system has to work here
# The libraries come from scripts/build-ffmpeg.sh, or ARTI_FFMPEG names their directory. On Windows this needs Git Bash.
set -e
cd "$(dirname "$0")/.."
case "$(uname -sm)" in
  "Darwin arm64") PLATFORM=macos-arm64 ;;
  Darwin*) PLATFORM=macos-x64 ;;
  MINGW* | MSYS*) PLATFORM=win64 ;;
  *) PLATFORM=linux64 ;;
esac
OUT=build/tests/media
mkdir -p "$OUT"
ARTI_FFMPEG=${ARTI_FFMPEG:-$PWD/build/ffmpeg/$PLATFORM}
export ARTI_FFMPEG
compile() {
  # shellcheck disable=SC2086
  "${FPC:-fpc}" $FPCFLAGS -Mdelphi -Sh -vew -gl -gh -Cr -Co -Fusrc "-FU$OUT" "-FE$OUT" "$1"
}
compile tests/MediaTests.dpr
HEAPTRC="log=$OUT/heap-$$.log" "$OUT/MediaTests" tests/media "$@"
grep '^0 unfreed memory blocks' "$OUT/heap-$$.log"

# The records of the unit have to be like those in the headers.
compile tests/Layout.dpr
"$OUT/Layout" > "$OUT/layout.c"
if [ -n "$ARTI_FFMPEG_HEADERS" ]; then
  "${CC:-cc}" -fsyntax-only "-I$ARTI_FFMPEG_HEADERS" "$OUT/layout.c"
  echo "The records are like those in the headers."
else
  echo "Left out: the records. ARTI_FFMPEG_HEADERS names the headers, build/ffmpeg/work-*/installed/arti-ffmpeg/include."
fi
