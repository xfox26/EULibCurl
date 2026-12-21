#!/usr/bin/env bash
# Build self-contained libcurl (HTTP/1.1 + HTTP/2 + OpenSSL 3.x + zlib + WebSockets)
# for one of the 6 canonical Threaded Euphoria architectures:
#   linux-x64, linux-x86, linux-arm64, linux-arm, windows-x64, windows-x86
#
# Output:
#   $OUT_DIR/libcurl.so.4   (Linux)
#   $OUT_DIR/libcurl.dll    (Windows)
#   $OUT_DIR/cacert.pem     (Mozilla CA bundle from curl.se)
#
# Dependencies (zlib, nghttp2, OpenSSL 3.x) are compiled statically into libcurl
# so the resulting shared library has zero extra runtime dependencies.

set -euo pipefail

PLATFORM="${1:?Usage: $0 <platform> [work_dir] [out_dir]}"
WORK_DIR="${2:-$(pwd)/build/${PLATFORM}}"
OUT_DIR="${3:-$(pwd)/dist-lib/${PLATFORM}}"
mkdir -p "$WORK_DIR" "$OUT_DIR"
WORK_DIR="$(cd "$WORK_DIR" && pwd)"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

ZLIB_VER="1.3.1"
NGHTTP2_VER="1.66.0"
OPENSSL_VER="3.5.0"
CURL_VER="8.15.0"

JOBS="${BUILD_JOBS:-$(nproc 2>/dev/null || echo 2)}"
SRC_DIR="${WORK_DIR}/src"
DEPS_DIR="${WORK_DIR}/deps"
mkdir -p "$SRC_DIR" "$DEPS_DIR" "$OUT_DIR"

IS_WIN=0
OPENSSL_TARGET=""
CMAKE_SYS="Linux"
CMAKE_PROC=""
CROSS_PREFIX=""
EXTRA_CFLAGS="-fPIC"
EXTRA_LDFLAGS=""

case "$PLATFORM" in
  linux-x64)
    OPENSSL_TARGET="linux-x86_64"
    CMAKE_SYS="Linux"
    CMAKE_PROC="x86_64"
    CROSS_PREFIX=""
    CC="x86_64-linux-gnu-gcc"
    AR="x86_64-linux-gnu-ar"
    RANLIB="x86_64-linux-gnu-ranlib"
    STRIP="x86_64-linux-gnu-strip"
    RC=""
    LIB_FILE="libcurl.so.4"
    ;;
  linux-x86)
    OPENSSL_TARGET="linux-x86"
    CMAKE_SYS="Linux"
    CMAKE_PROC="i686"
    CROSS_PREFIX="i686-linux-gnu-"
    CC="i686-linux-gnu-gcc"
    AR="i686-linux-gnu-ar"
    RANLIB="i686-linux-gnu-ranlib"
    STRIP="i686-linux-gnu-strip"
    RC=""
    EXTRA_CFLAGS="-fPIC -m32"
    EXTRA_LDFLAGS="-m32"
    LIB_FILE="libcurl.so.4"
    ;;
  linux-arm64)
    OPENSSL_TARGET="linux-aarch64"
    CMAKE_SYS="Linux"
    CMAKE_PROC="aarch64"
    CROSS_PREFIX="aarch64-linux-gnu-"
    CC="aarch64-linux-gnu-gcc"
    AR="aarch64-linux-gnu-ar"
    RANLIB="aarch64-linux-gnu-ranlib"
    STRIP="aarch64-linux-gnu-strip"
    RC=""
    LIB_FILE="libcurl.so.4"
    ;;
  linux-arm)
    OPENSSL_TARGET="linux-armv4"
    CMAKE_SYS="Linux"
    CMAKE_PROC="armv7l"
    CROSS_PREFIX="arm-linux-gnueabihf-"
    CC="arm-linux-gnueabihf-gcc"
    AR="arm-linux-gnueabihf-ar"
    RANLIB="arm-linux-gnueabihf-ranlib"
    STRIP="arm-linux-gnueabihf-strip"
    RC=""
    LIB_FILE="libcurl.so.4"
    ;;
  windows-x64)
    IS_WIN=1
    OPENSSL_TARGET="mingw64"
    CMAKE_SYS="Windows"
    CMAKE_PROC="x86_64"
    CROSS_PREFIX="x86_64-w64-mingw32-"
    CC="x86_64-w64-mingw32-gcc"
    AR="x86_64-w64-mingw32-ar"
    RANLIB="x86_64-w64-mingw32-ranlib"
    STRIP="x86_64-w64-mingw32-strip"
    RC="x86_64-w64-mingw32-windres"
    EXTRA_CFLAGS="-D_WIN32_WINNT=0x0600 -DNGHTTP2_STATICLIB"
    EXTRA_LDFLAGS="-static-libgcc"
    LIB_FILE="libcurl.dll"
    ;;
  windows-x86)
    IS_WIN=1
    OPENSSL_TARGET="mingw"
    CMAKE_SYS="Windows"
    CMAKE_PROC="i686"
    CROSS_PREFIX="i686-w64-mingw32-"
    CC="i686-w64-mingw32-gcc"
    AR="i686-w64-mingw32-ar"
    RANLIB="i686-w64-mingw32-ranlib"
    STRIP="i686-w64-mingw32-strip"
    RC="i686-w64-mingw32-windres"
    EXTRA_CFLAGS="-D_WIN32_WINNT=0x0600 -DNGHTTP2_STATICLIB"
    EXTRA_LDFLAGS="-static-libgcc"
    LIB_FILE="libcurl.dll"
    ;;
  *)
    echo "Unknown platform: $PLATFORM" >&2
    exit 1
    ;;
esac

fetch_and_extract() {
  local name="$1" url="$2" archive="$3"
  if [ ! -d "${SRC_DIR}/${name}" ]; then
    echo "=== Fetching ${name} ==="
    curl -fsSL "$url" -o "${SRC_DIR}/${archive}"
    mkdir -p "${SRC_DIR}/${name}"
    tar -xf "${SRC_DIR}/${archive}" -C "${SRC_DIR}/${name}" --strip-components=1
  fi
}

CMAKE_RC_OPT=()
if [ -n "$RC" ]; then
  CMAKE_RC_OPT=("-DCMAKE_RC_COMPILER=${RC}")
fi

# 1. zlib (static)
if [ ! -f "${DEPS_DIR}/lib/libz.a" ] && [ ! -f "${DEPS_DIR}/lib/libzs.a" ]; then
  fetch_and_extract "zlib" \
    "https://github.com/madler/zlib/releases/download/v${ZLIB_VER}/zlib-${ZLIB_VER}.tar.gz" \
    "zlib.tar.gz"
  echo "=== Building zlib ${ZLIB_VER} (${PLATFORM}) ==="
  cmake -S "${SRC_DIR}/zlib" -B "${WORK_DIR}/build-zlib" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SYSTEM_NAME="$CMAKE_SYS" \
    -DCMAKE_SYSTEM_PROCESSOR="$CMAKE_PROC" \
    -DCMAKE_C_COMPILER="$CC" \
    "${CMAKE_RC_OPT[@]}" \
    -DCMAKE_C_FLAGS="-O2 ${EXTRA_CFLAGS}" \
    -DCMAKE_INSTALL_PREFIX="$DEPS_DIR" \
    -DBUILD_SHARED_LIBS=OFF \
    -DZLIB_BUILD_EXAMPLES=OFF
  cmake --build "${WORK_DIR}/build-zlib" -j"$JOBS"
  cmake --install "${WORK_DIR}/build-zlib"
fi

# Normalize zlib static library name (MinGW CMake installs libzlibstatic.a)
ZLIB_LIB="${DEPS_DIR}/lib/libz.a"
if [ ! -f "$ZLIB_LIB" ]; then
  if [ -f "${DEPS_DIR}/lib/libzs.a" ]; then
    ZLIB_LIB="${DEPS_DIR}/lib/libzs.a"
  elif [ -f "${DEPS_DIR}/lib/libzlibstatic.a" ]; then
    ZLIB_LIB="${DEPS_DIR}/lib/libzlibstatic.a"
  else
    ZLIB_LIB="$(find "${DEPS_DIR}/lib" -name '*z*.a' | head -n1)"
  fi
fi
echo "Using ZLIB_LIB=$ZLIB_LIB"

# 2. nghttp2 (static library only)
if [ ! -f "${DEPS_DIR}/lib/libnghttp2.a" ]; then
  fetch_and_extract "nghttp2" \
    "https://github.com/nghttp2/nghttp2/releases/download/v${NGHTTP2_VER}/nghttp2-${NGHTTP2_VER}.tar.gz" \
    "nghttp2.tar.gz"
  echo "=== Building nghttp2 ${NGHTTP2_VER} (${PLATFORM}) ==="
  cmake -S "${SRC_DIR}/nghttp2" -B "${WORK_DIR}/build-nghttp2" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SYSTEM_NAME="$CMAKE_SYS" \
    -DCMAKE_SYSTEM_PROCESSOR="$CMAKE_PROC" \
    -DCMAKE_C_COMPILER="$CC" \
    "${CMAKE_RC_OPT[@]}" \
    -DCMAKE_C_FLAGS="-O2 ${EXTRA_CFLAGS}" \
    -DCMAKE_INSTALL_PREFIX="$DEPS_DIR" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DBUILD_SHARED_LIBS=OFF \
    -DBUILD_STATIC_LIBS=ON \
    -DENABLE_LIB_ONLY=ON \
    -DENABLE_DOC=OFF \
    -DENABLE_APP=OFF \
    -DENABLE_EXAMPLES=OFF \
    -DENABLE_FAILMALLOC=OFF \
    -DENABLE_HPACK_TOOLS=OFF \
    -DBUILD_TESTING=OFF
  cmake --build "${WORK_DIR}/build-nghttp2" -j"$JOBS"
  cmake --install "${WORK_DIR}/build-nghttp2"
fi

# 3. OpenSSL 3.x (static)
if [ ! -f "${DEPS_DIR}/lib/libssl.a" ] || [ ! -f "${DEPS_DIR}/lib/libcrypto.a" ]; then
  fetch_and_extract "openssl" \
    "https://github.com/openssl/openssl/releases/download/openssl-${OPENSSL_VER}/openssl-${OPENSSL_VER}.tar.gz" \
    "openssl.tar.gz"
  echo "=== Building OpenSSL ${OPENSSL_VER} (${PLATFORM} -> ${OPENSSL_TARGET}) ==="
  mkdir -p "${WORK_DIR}/build-openssl"
  (
    cd "${WORK_DIR}/build-openssl"
    unset CC AR RANLIB LD
    OPENSSL_CROSS_OPT=()
    if [ -n "$CROSS_PREFIX" ]; then
      OPENSSL_CROSS_OPT=("--cross-compile-prefix=${CROSS_PREFIX}")
    fi
    perl "${SRC_DIR}/openssl/Configure" "$OPENSSL_TARGET" \
      "${OPENSSL_CROSS_OPT[@]}" \
      --prefix="$DEPS_DIR" \
      --libdir=lib \
      no-shared no-tests no-docs no-apps no-dso no-engine no-legacy no-quic no-module \
      "${EXTRA_CFLAGS}"
    make -j"$JOBS" build_libs
    make install_dev
  )
fi

# 4. libcurl (shared, linking static zlib + nghttp2 + OpenSSL 3.x)
fetch_and_extract "curl" \
  "https://curl.se/download/curl-${CURL_VER}.tar.gz" \
  "curl.tar.gz"
echo "=== Building libcurl ${CURL_VER} (${PLATFORM}) ==="

CURL_EXTRA_CMAKE=()
if [ "$IS_WIN" -eq 1 ]; then
  CURL_LINKER_FLAGS="-static-libgcc -Wl,--exclude-libs,ALL"
  CURL_EXTRA_CMAKE+=(
    "-DCURL_USE_SCHANNEL=OFF"
    "-DCURL_WINDOWS_SSPI=OFF"
    "-DCMAKE_C_STANDARD_LIBRARIES=-lws2_32 -lcrypt32 -lbcrypt -ladvapi32 -luser32 -lkernel32"
  )
else
  CURL_LINKER_FLAGS="${EXTRA_LDFLAGS} -Wl,--exclude-libs,ALL"
  CURL_EXTRA_CMAKE+=(
    "-DCURL_CA_FALLBACK=ON"
    "-DCMAKE_C_STANDARD_LIBRARIES=-lpthread -ldl -lm"
  )
fi

cmake -S "${SRC_DIR}/curl" -B "${WORK_DIR}/build-curl" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_SYSTEM_NAME="$CMAKE_SYS" \
  -DCMAKE_SYSTEM_PROCESSOR="$CMAKE_PROC" \
  -DCMAKE_C_COMPILER="$CC" \
  -DCMAKE_AR="$(command -v "$AR")" \
  -DCMAKE_RANLIB="$(command -v "$RANLIB")" \
  "${CMAKE_RC_OPT[@]}" \
  -DCMAKE_PREFIX_PATH="$DEPS_DIR" \
  -DCMAKE_C_FLAGS="-O2 ${EXTRA_CFLAGS}" \
  -DCMAKE_SHARED_LINKER_FLAGS="$CURL_LINKER_FLAGS" \
  -DCMAKE_INSTALL_PREFIX="${WORK_DIR}/install-curl" \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DBUILD_SHARED_LIBS=ON \
  -DBUILD_STATIC_LIBS=OFF \
  -DBUILD_CURL_EXE=OFF \
  -DBUILD_TESTING=OFF \
  -DBUILD_EXAMPLES=OFF \
  -DBUILD_LIBCURL_DOCS=OFF \
  -DBUILD_MISC_DOCS=OFF \
  -DENABLE_CURL_MANUAL=OFF \
  -DENABLE_THREADED_RESOLVER=ON \
  -DCURL_USE_OPENSSL=ON \
  -DOPENSSL_USE_STATIC_LIBS=TRUE \
  -DOPENSSL_ROOT_DIR="$DEPS_DIR" \
  -DOPENSSL_INCLUDE_DIR="${DEPS_DIR}/include" \
  -DOPENSSL_SSL_LIBRARY="${DEPS_DIR}/lib/libssl.a" \
  -DOPENSSL_CRYPTO_LIBRARY="${DEPS_DIR}/lib/libcrypto.a" \
  -DCURL_ZLIB=ON \
  -DZLIB_ROOT="$DEPS_DIR" \
  -DZLIB_INCLUDE_DIR="${DEPS_DIR}/include" \
  -DZLIB_LIBRARY="$ZLIB_LIB" \
  -DUSE_NGHTTP2=ON \
  -DNGHTTP2_INCLUDE_DIR="${DEPS_DIR}/include" \
  -DNGHTTP2_LIBRARY="${DEPS_DIR}/lib/libnghttp2.a" \
  -DUSE_WEBSOCKETS=ON \
  -DCURL_DISABLE_FORM_API=OFF \
  -DCURL_DISABLE_LDAP=ON \
  -DCURL_DISABLE_LDAPS=ON \
  -DCURL_DISABLE_LIBCURL_OPTION=OFF \
  -DCURL_USE_LIBPSL=OFF \
  -DCURL_USE_LIBSSH2=OFF \
  -DCURL_BROTLI=OFF \
  -DCURL_ZSTD=OFF \
  -DCURL_USE_LIBIDN2=OFF \
  -DUSE_LIBRTMP=OFF \
  -DCURL_DISABLE_SRP=ON \
  "${CURL_EXTRA_CMAKE[@]}"

cmake --build "${WORK_DIR}/build-curl" -j"$JOBS"

if [ "$IS_WIN" -eq 1 ]; then
  BUILT_LIB="$(find "${WORK_DIR}/build-curl/lib" -maxdepth 1 -name 'libcurl*.dll' | head -n1)"
  cp "$BUILT_LIB" "${OUT_DIR}/libcurl.dll"
  "$STRIP" --strip-unneeded "${OUT_DIR}/libcurl.dll"
else
  BUILT_LIB="$(readlink -f "${WORK_DIR}/build-curl/lib/libcurl.so.4")"
  cp "$BUILT_LIB" "${OUT_DIR}/libcurl.so.4"
  "$STRIP" --strip-unneeded "${OUT_DIR}/libcurl.so.4"
fi

# 5. Bundle Mozilla CA certificates
echo "=== Downloading cacert.pem ==="
curl -fsSL "https://curl.se/ca/cacert.pem" -o "${OUT_DIR}/cacert.pem"

echo "=== Built ${OUT_DIR}/${LIB_FILE} ==="
ls -lh "${OUT_DIR}"
