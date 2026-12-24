#!/usr/bin/env bash
set -euo pipefail

CORE_REF="v32.1"
CORE_COMMIT="f0de87f040621468b956f01f526a43a010310501"
CORE_DIR="${RUNNER_TEMP:-/tmp}/bitcoin-core-secp256k1-${CORE_REF}"
BUILD_DIR="${RUNNER_TEMP:-/tmp}/bitcoin-core-secp256k1-android"
NDK_VERSION="27.2.12479018"
NDK_ROOT="${ANDROID_HOME}/ndk/${NDK_VERSION}"
CMAKE_TOOLCHAIN="${NDK_ROOT}/build/cmake/android.toolchain.cmake"
LLVM_BIN="${NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin"

if [[ ! -f "${CMAKE_TOOLCHAIN}" ]]; then
  echo "Android NDK CMake toolchain not found: ${CMAKE_TOOLCHAIN}" >&2
  exit 1
fi

git clone --depth 1 --branch "${CORE_REF}" https://github.com/bitcoin/bitcoin.git "${CORE_DIR}"
cd "${CORE_DIR}"
ACTUAL_COMMIT="$(git rev-parse HEAD)"
if [[ "${ACTUAL_COMMIT}" != "${CORE_COMMIT}" ]]; then
  echo "Unexpected Bitcoin Core commit: ${ACTUAL_COMMIT}; expected ${CORE_COMMIT}" >&2
  exit 1
fi

echo "Bitcoin Core source: ${CORE_REF} (${ACTUAL_COMMIT})"
echo "Building vendored libsecp256k1 for Android ARM64/Bionic"

cmake -S src/secp256k1 -B "${BUILD_DIR}" \
  -DCMAKE_TOOLCHAIN_FILE="${CMAKE_TOOLCHAIN}" \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=26 \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=OFF \
  -DSECP256K1_INSTALL=OFF \
  -DSECP256K1_BUILD_TESTS=OFF \
  -DSECP256K1_BUILD_EXHAUSTIVE_TESTS=OFF \
  -DSECP256K1_BUILD_CTIME_TESTS=OFF \
  -DSECP256K1_BUILD_BENCHMARK=OFF \
  -DSECP256K1_BUILD_EXAMPLES=OFF \
  -DSECP256K1_ENABLE_MODULE_RECOVERY=ON

cmake --build "${BUILD_DIR}" --target secp256k1 --parallel 2

ARCHIVE="${BUILD_DIR}/lib/libsecp256k1.a"
if [[ ! -s "${ARCHIVE}" ]]; then
  echo "Expected static library was not produced: ${ARCHIVE}" >&2
  find "${BUILD_DIR}" -maxdepth 4 -type f -print
  exit 1
fi

# Inspect every object in the archive. A single host object would invalidate
# this cross-compiled dependency artifact.
VERIFY_DIR="${RUNNER_TEMP:-/tmp}/secp256k1-archive-verify"
mkdir -p "${VERIFY_DIR}"
(
  cd "${VERIFY_DIR}"
  "${LLVM_BIN}/llvm-ar" x "${ARCHIVE}"
  mapfile -t objects < <(find . -type f -name '*.o' -print | sort)
  if [[ ${#objects[@]} -eq 0 ]]; then
    echo "No object files found in libsecp256k1 archive" >&2
    exit 1
  fi
  for object in "${objects[@]}"; do
    header="$("${LLVM_BIN}/llvm-readelf" -h "${object}")"
    if ! grep -q 'Machine:.*AArch64' <<<"${header}"; then
      echo "Non-AArch64 object found in archive: ${object}" >&2
      echo "${header}" >&2
      exit 1
    fi
  done
  echo "Verified ${#objects[@]} archive objects: all ELF AArch64."
)

sha256sum "${ARCHIVE}"
echo "PASS: Bitcoin Core v32.1 vendored libsecp256k1 built as an Android ARM64/Bionic static library."
echo "LIMITATION: this validates one dependency only; bitcoind and its remaining dependencies are not yet built or runnable."
