#!/usr/bin/env bash
set -euo pipefail

# Build the real Bitcoin Core v32.1 daemon for Android Bionic / arm64-v8a.
# This is an experimental Android port build, not an upstream-supported target.
CORE_REF="v32.1"
CORE_COMMIT="f0de87f040621468b956f01f526a43a010310501"
ROOT="${RUNNER_TEMP:-/tmp}"
CORE_DIR="${ROOT}/bitcoin-core-daemon-android-${CORE_REF}"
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

echo "== Install host Boost headers and CMake package metadata =="
sudo apt-get update
sudo apt-get install --yes --no-install-recommends libboost-dev libboost1.83-dev libboost-all-dev
BOOST_CONFIG="$(find /usr -path '*/cmake/Boost-*/BoostConfig.cmake' -print -quit)"
BOOST_HEADERS_CONFIG="$(find /usr -path '*/cmake/boost_headers-*/boost_headers-config.cmake' -print -quit)"
if [[ -z "${BOOST_CONFIG}" || -z "${BOOST_HEADERS_CONFIG}" ]]; then
  echo "Boost CMake package metadata is incomplete." >&2
  echo "BoostConfig.cmake: ${BOOST_CONFIG:-missing}" >&2
  echo "boost_headers-config.cmake: ${BOOST_HEADERS_CONFIG:-missing}" >&2
  dpkg -L libboost1.83-dev | grep -E 'BoostConfig|boost_headers' || true
  exit 1
fi
BOOST_DIR="$(dirname "${BOOST_CONFIG}")"
BOOST_HEADERS_DIR="$(dirname "${BOOST_HEADERS_CONFIG}")"
echo "Using Boost package metadata: ${BOOST_DIR}"
echo "Using Boost headers component metadata: ${BOOST_HEADERS_DIR}"

echo "== Fetch pinned Boost.MultiIndex headers =="
BOOST_ARCHIVE="${ROOT}/boost_1_83_0.tar.bz2"
BOOST_SOURCE="${ROOT}/boost_1_83_0"
curl --fail --location --retry 3 --output "${BOOST_ARCHIVE}" \
  https://archives.boost.io/release/1.83.0/source/boost_1_83_0.tar.bz2
echo "6478edfe2f3305127cffe8caf73ea0176c53769f4bf1585be237eb30798c3b8e  ${BOOST_ARCHIVE}" | sha256sum --check
tar -xjf "${BOOST_ARCHIVE}" -C "${ROOT}"
test -s "${BOOST_SOURCE}/boost/config.hpp"
test -s "${BOOST_SOURCE}/boost/multi_index/hashed_index.hpp"
echo "Using complete pinned Boost 1.83.0 headers from ${BOOST_SOURCE}"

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
  -DBoost_DIR="${BOOST_DIR}" \
  -Dboost_headers_DIR="${BOOST_HEADERS_DIR}" \
  -DCMAKE_CXX_FLAGS="-I${BOOST_SOURCE}" \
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
