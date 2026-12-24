#!/usr/bin/env bash
set -euo pipefail

# Build the real Bitcoin Core v32.1 daemon for Android Bionic / arm64-v8a.
# This is an experimental Android port build, not an upstream-supported target.
CORE_REF="v32.1"
CORE_COMMIT="f0de87f040621468b956f01f526a43a010310501"
BOOST_VERSION="1.91.0-1"
BOOST_SHA256="8a82bd11a720c70923806c36ee5c26dbd2d630c1eaa1d8fad9a7bd5529908a26"
ROOT="${RUNNER_TEMP:-/tmp}"
CORE_DIR="${ROOT}/bitcoin-core-daemon-android-${CORE_REF}"
BOOST_ARCHIVE="${ROOT}/boost-${BOOST_VERSION}-cmake.tar.gz"
BOOST_SRC="${ROOT}/boost-${BOOST_VERSION}-src"
BOOST_BUILD="${ROOT}/boost-${BOOST_VERSION}-host-build"
BOOST_PREFIX="${ROOT}/boost-${BOOST_VERSION}-host-install"
BUILD_DIR="${ROOT}/bitcoin-core-bitcoind-android"
NDK_VERSION="27.2.12479018"
NDK_ROOT="${ANDROID_HOME}/ndk/${NDK_VERSION}"
CMAKE_TOOLCHAIN="${NDK_ROOT}/build/cmake/android.toolchain.cmake"
LLVM_BIN="${NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin"

for required in "${CMAKE_TOOLCHAIN}" "${LLVM_BIN}/llvm-readelf"; do
  if [[ ! -e "${required}" ]]; then
    echo "Required Android NDK tool not found: ${required}" >&2
    exit 1
  fi
done

echo "== Download and verify Boost ${BOOST_VERSION} (headers only) =="
curl --fail --location --retry 3 --output "${BOOST_ARCHIVE}" \
  "https://github.com/boostorg/boost/releases/download/boost-${BOOST_VERSION}/boost-${BOOST_VERSION}-cmake.tar.gz"
echo "${BOOST_SHA256}  ${BOOST_ARCHIVE}" | sha256sum --check
mkdir -p "${BOOST_SRC}"
tar -xzf "${BOOST_ARCHIVE}" -C "${BOOST_SRC}" --strip-components=1
cmake -S "${BOOST_SRC}" -B "${BOOST_BUILD}" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="${BOOST_PREFIX}" \
  -DBOOST_INCLUDE_LIBRARIES="multi_index;test" \
  -DBOOST_TEST_HEADERS_ONLY=ON \
  -DBOOST_ENABLE_MPI=OFF \
  -DBOOST_ENABLE_PYTHON=OFF \
  -DBOOST_INSTALL_LAYOUT=system \
  -DBUILD_TESTING=OFF \
  -DCMAKE_DISABLE_FIND_PACKAGE_ICU=ON \
  -DCMAKE_INSTALL_INCLUDEDIR=boost/include
cmake --build "${BOOST_BUILD}" --parallel 2
cmake --install "${BOOST_BUILD}"

echo "== Checkout pinned Bitcoin Core ${CORE_REF} =="
git clone --depth 1 --branch "${CORE_REF}" https://github.com/bitcoin/bitcoin.git "${CORE_DIR}"
cd "${CORE_DIR}"
ACTUAL_COMMIT="$(git rev-parse HEAD)"
if [[ "${ACTUAL_COMMIT}" != "${CORE_COMMIT}" ]]; then
  echo "Unexpected Bitcoin Core commit: ${ACTUAL_COMMIT}; expected ${CORE_COMMIT}" >&2
  exit 1
fi
echo "Bitcoin Core source: ${CORE_REF} (${ACTUAL_COMMIT})"

echo "== Configure real bitcoind for Android Bionic =="
cmake -S . -B "${BUILD_DIR}" \
  -DCMAKE_TOOLCHAIN_FILE="${CMAKE_TOOLCHAIN}" \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=26 \
  -DBoost_ROOT="${BOOST_PREFIX}" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_STANDARD=20 \
  -DBUILD_DAEMON=ON \
  -DBUILD_BITCOIN_BIN=OFF \
  -DBUILD_CLI=OFF \
  -DBUILD_TESTS=OFF \
  -DBUILD_TX=OFF \
  -DBUILD_UTIL=OFF \
  -DBUILD_GUI=OFF \
  -DENABLE_WALLET=OFF \
  -DENABLE_IPC=OFF \
  -DENABLE_EXTERNAL_SIGNER=OFF \
  -DWITH_ZMQ=OFF \
  -DWITH_USDT=OFF \
  -DWITH_EMBEDDED_ASMAP=ON \
  -DWITH_CCACHE=OFF

echo "== Compile Bitcoin Core bitcoind =="
cmake --build "${BUILD_DIR}" --target bitcoind --parallel 2

BITCOIND="${BUILD_DIR}/bin/bitcoind"
if [[ ! -s "${BITCOIND}" ]]; then
  echo "bitcoind executable was not produced: ${BITCOIND}" >&2
  find "${BUILD_DIR}" -maxdepth 4 -type f -name '*bitcoind*' -print
  exit 1
fi

echo "== Verify Android executable architecture and runtime linkage =="
"${LLVM_BIN}/llvm-readelf" -h "${BITCOIND}" | tee "${ROOT}/bitcoind-elf-header.txt"
grep -q 'Class:.*ELF64' "${ROOT}/bitcoind-elf-header.txt"
grep -q 'Machine:.*AArch64' "${ROOT}/bitcoind-elf-header.txt"
"${LLVM_BIN}/llvm-readelf" -l "${BITCOIND}" | tee "${ROOT}/bitcoind-program-headers.txt"
"${LLVM_BIN}/llvm-readelf" -d "${BITCOIND}" | tee "${ROOT}/bitcoind-dynamic-section.txt"
sha256sum "${BITCOIND}"
ls -lh "${BITCOIND}"

echo "PASS: Bitcoin Core v32.1 bitcoind was cross-compiled for Android ARM64/Bionic."
echo "LIMITATION: on-device execution, P2P, consensus validation, storage, pruning, and Android lifecycle are not yet verified."
