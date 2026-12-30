#!/bin/sh
# Builds the libraries of FFmpeg for one platform, under the LGPL:
# build/ffmpeg/<platform>.tar.gz, next to a directory with the same files.
# Usage: scripts/build-ffmpeg.sh macos-arm64|macos-x64|linux64|win64
#   macos-*  on a Mac with Xcode's command line tools. nasm for macos-x64
#   linux64  on Linux x86-64 with gcc, nasm, pkg-config, python3
#   win64    on Linux with mingw-w64, its zlib, nasm
# It deletes nothing. Delete build/ffmpeg/<platform> before building that platform again.
# NEVER add --enable-gpl, --enable-nonfree or a library under the GPL, such as x264. The packages that use this could
# then not be used in closed programs.
set -eu
cd "$(dirname "$0")/.."
ROOT=$PWD
OUT=$ROOT/build/ffmpeg
PLATFORM=${1:-}
# The commits are what is checked: git makes sure that the files belong to them.
FFMPEG_TAG=n9.1 FFMPEG_COMMIT=74e4393595cf2b5857f0da925c4e0dd74ea306e5
LIBVA_TAG=2.24.1 LIBVA_COMMIT=710eb465c6277ee2cac3e6948767b01eebe7e77a
NVIDIA_TAG=n13.0.19.1 NVIDIA_COMMIT=88fee5c37318c991a8762d423530f91681e32e3a
JOBS=$(getconf _NPROCESSORS_ONLN)

case $PLATFORM in
  macos-arm64 | macos-x64 | linux64 | win64) ;;
  *) echo "Usage: $0 macos-arm64|macos-x64|linux64|win64" >&2; exit 2 ;;
esac

# get <name> <address> <tag> <commit>
get() {
  if [ ! -d "$OUT/$1" ]; then
    git -c advice.detachedHead=false clone -q --depth 1 --branch "$3" "$2" "$OUT/$1"
  fi
  if [ "$(git -C "$OUT/$1" rev-parse HEAD)" != "$4" ] || [ -n "$(git -C "$OUT/$1" status --porcelain)" ]; then
    echo "$OUT/$1 is not what was expected. Delete it and try again." >&2
    exit 1
  fi
}

sum() {
  if command -v sha256sum > /dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1
}

mkdir -p "$OUT"
if [ -e "$OUT/$PLATFORM" ]; then
  echo "$OUT/$PLATFORM is there already. Delete it to build again." >&2
  exit 1
fi
get source https://github.com/FFmpeg/FFmpeg $FFMPEG_TAG $FFMPEG_COMMIT
WORK=$(mktemp -d "$OUT/work-$PLATFORM.XXXXXX")
mkdir "$WORK/config" "$WORK/result"

# Only what is named here goes in. What configure finds on this computer does not.
set -- --prefix=/arti-ffmpeg --disable-autodetect --disable-static --enable-shared --disable-programs --disable-doc \
  --disable-avdevice --disable-avfilter --disable-network --disable-debug --enable-zlib
case $PLATFORM in
  macos-*)
    ARCH=arm64 SYSTEM=11.0
    [ "$PLATFORM" = macos-arm64 ] || ARCH=x86_64
    set -- "$@" --arch=$ARCH --cc="clang -arch $ARCH" --install-name-dir=@loader_path \
      --extra-cflags="-mmacosx-version-min=$SYSTEM" --extra-ldflags="-mmacosx-version-min=$SYSTEM" \
      --enable-videotoolbox --enable-audiotoolbox
    [ "$(uname -m)" = $ARCH ] || set -- "$@" --enable-cross-compile --target-os=darwin
    NEEDED="VIDEOTOOLBOX AUDIOTOOLBOX H264_VIDEOTOOLBOX_HWACCEL H264_VIDEOTOOLBOX_ENCODER"
    FILES='lib/lib*.dylib'
    ;;
  linux64)
    get libva https://github.com/intel/libva $LIBVA_TAG $LIBVA_COMMIT
    get nvidia https://github.com/FFmpeg/nv-codec-headers $NVIDIA_TAG $NVIDIA_COMMIT
    INCLUDE=$WORK/config/include
    mkdir -p "$INCLUDE/va"
    cp "$OUT"/libva/va/*.h "$OUT"/libva/va/drm/*.h "$INCLUDE/va"
    number() { sed -n "s/^ *va_api_$1_version *= *\([0-9]*\).*/\1/p" "$OUT/libva/meson.build"; }
    MAJOR=$(number major) MINOR=$(number minor) MICRO=$(number micro)
    sed -e "s/@VA_API_MAJOR_VERSION@/$MAJOR/; s/@VA_API_MINOR_VERSION@/$MINOR/; s/@VA_API_MICRO_VERSION@/$MICRO/" \
      -e "s/@VA_API_VERSION@/$MAJOR.$MINOR.$MICRO/" "$OUT/libva/va/va_version.h.in" > "$INCLUDE/va/va_version.h"
    python3 -I scripts/va/make-stub.py "$OUT/source" "$WORK/config/va.c"
    gcc -O2 -fPIC -c "$WORK/config/va.c" -o "$WORK/config/va.o"
    ar rcs "$WORK/config/libartiva.a" "$WORK/config/va.o"
    for NAME in libva libva-drm; do
      printf 'Name: %s\nDescription: opened when needed\nVersion: %s\nLibs: -L%s -lartiva -ldl -lpthread\nCflags: -I%s\n' \
        $NAME "$MAJOR.$MINOR.$MICRO" "$WORK/config" "$INCLUDE" > "$WORK/config/$NAME.pc"
    done
    cp -R "$OUT/nvidia/include/ffnvcodec" "$INCLUDE"
    printf 'Name: ffnvcodec\nDescription: headers\nVersion: %s\nCflags: -I%s\n' "${NVIDIA_TAG#n}" "$INCLUDE" \
      > "$WORK/config/ffnvcodec.pc"
    export PKG_CONFIG_LIBDIR="$WORK/config"
    set -- "$@" --enable-vaapi --enable-ffnvcodec --enable-nvdec --enable-cuvid --enable-nvenc
    NEEDED="VAAPI NVDEC H264_VAAPI_HWACCEL H264_NVDEC_HWACCEL H264_VAAPI_ENCODER H264_NVENC_ENCODER"
    FILES='lib/lib*.so.*'
    ;;
  win64)
    set -- "$@" --arch=x86_64 --target-os=mingw32 --cross-prefix=x86_64-w64-mingw32- --enable-cross-compile \
      --disable-pthreads --enable-w32threads --extra-ldflags='-static-libgcc -static' --pkg-config=false \
      --enable-d3d11va --enable-dxva2 --enable-mediafoundation
    NEEDED="D3D11VA DXVA2 MEDIAFOUNDATION H264_D3D11VA_HWACCEL H264_MF_ENCODER"
    FILES='bin/*.dll'
    ;;
esac
printf '%s\n' "$@" | sed "s|$ROOT|.|g" > "$WORK/options"

cd "$WORK"
echo "$PLATFORM: configure..."
"$OUT/source/configure" "$@" > configure.log 2>&1 || { tail -30 configure.log ffbuild/config.log >&2; exit 1; }
for NAME in $NEEDED; do
  grep -q "^#define CONFIG_$NAME 1" config.h config_components.h || { echo "$NAME is missing." >&2; exit 1; }
done
grep -q '^#define FFMPEG_LICENSE "LGPL version 2.1 or later"' config.h || { echo "This is not the LGPL 2.1." >&2; exit 1; }
echo "$PLATFORM: make..."
make -j "$JOBS" > make.log 2>&1 || { grep 'rror' make.log | head -20 >&2; tail -20 make.log >&2; exit 1; }
make install DESTDIR="$WORK/installed" > install.log 2>&1

# They have no search path: ArtiFFmpeg.Lib opens them in the order in which they need each other.
# One file for each library, under the name by which the others ask for it: libavutil.so.61, libavutil.61.dylib
for FILE in "$WORK"/installed/arti-ffmpeg/$FILES; do
  case ${FILE##*/} in
    *.so.*.* | *.*.*.dylib) continue ;;
    *.so.* | *.*.dylib | *.dll) cp -L "$FILE" "$WORK/result/" ;;
  esac
done
cd "$WORK/result"
case $PLATFORM in
  linux64) strip --strip-unneeded ./* ;;
  win64) x86_64-w64-mingw32-strip --strip-unneeded ./* ;;
  macos-*) strip -x ./*; codesign --force -s - ./* ;;
esac
cp "$OUT/source/COPYING.LGPLv2.1" COPYING.LGPLv2.1.txt
{
  sed "s/@VERSION@/${FFMPEG_TAG#n}/g; s/@COMMIT@/$FFMPEG_COMMIT/g" "$ROOT/scripts/ffmpeg-notice.txt"
  echo
  echo "Options of configure for $PLATFORM:"
  sed 's/^/  /' "$WORK/options"
} > NOTICE.txt
chmod 644 ./*
export LC_ALL=C
COPYFILE_DISABLE=1 tar --format ustar -czf "$OUT/$PLATFORM.tar.gz" *
# As "arti library pack" counts it
for NAME in *; do
  echo "$(sum "$NAME")  $NAME"
done > "$WORK/files.txt"
echo "$PLATFORM: \"hash\": \"sha256:$(sum "$WORK/files.txt")\"" | tee "$OUT/$PLATFORM.hash"
mv "$WORK/result" "$OUT/$PLATFORM"
ls -l "$OUT/$PLATFORM"
