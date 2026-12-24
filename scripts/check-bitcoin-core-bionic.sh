#!/usr/bin/env bash
set -euo pipefail

CORE_REF="v32.1"
CORE_DIR="${RUNNER_TEMP:-/tmp}/bitcoin-core-${CORE_REF}"
NDK_VERSION="27.2.12479018"
NDK_ROOT="${ANDROID_HOME}/ndk/${NDK_VERSION}"
CLANGXX="${NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang++"

if [[ ! -x "${CLANGXX}" ]]; then
  echo "Android NDK clang++ not found: ${CLANGXX}" >&2
  exit 1
fi

git clone --depth 1 --branch "${CORE_REF}" https://github.com/bitcoin/bitcoin.git "${CORE_DIR}"
cd "${CORE_DIR}"

echo "Bitcoin Core source ref: $(git describe --tags --exact-match)"
echo "Android target compiler: ${CLANGXX}"

mkdir -p "${RUNNER_TEMP}/bitcoin-core-bionic-objects"

# Compile actual upstream Bitcoin Core arithmetic/consensus utility translation
# units for Android Bionic. This is a porting smoke test, not a daemon build.
"${CLANGXX}" -std=c++20 -O2 -fPIC -Wall -Wextra \
  -I src -I src/secp256k1/include \
  -c src/arith_uint256.cpp \
  -o "${RUNNER_TEMP}/bitcoin-core-bionic-objects/arith_uint256.o"

"${CLANGXX}" -std=c++20 -O2 -fPIC -Wall -Wextra \
  -I src -I src/secp256k1/include \
  -c src/uint256.cpp \
  -o "${RUNNER_TEMP}/bitcoin-core-bionic-objects/uint256.o"

"${NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-readelf" -h \
  "${RUNNER_TEMP}/bitcoin-core-bionic-objects/arith_uint256.o" | grep -E 'Class:|Machine:'
"${NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-readelf" -h \
  "${RUNNER_TEMP}/bitcoin-core-bionic-objects/uint256.o" | grep -E 'Class:|Machine:'

echo "PASS: selected upstream Bitcoin Core v32.1 C++ translation units compile for Android ARM64/Bionic."
echo "LIMITATION: this does not build or run bitcoind; remaining dependencies and runtime compatibility are not yet validated."
