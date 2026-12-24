# Android native Bitcoin Core integration

## Confirmed target

- Device ABI: `arm64-v8a` (AArch64)
- Chain: Bitcoin mainnet
- Validation mode: full consensus validation
- Storage mode: pruned node, initially targeting 10 GiB (`prune=10240`)
- Wallet: disabled for the first node milestone
- RPC: loopback only; never bind RPC to a public interface

A pruned node still downloads and validates the blockchain from genesis. Pruning limits retained block data; it does not remove the initial synchronization workload.

## Important compatibility gate

Bitcoin Core's documented supported platforms are Linux, macOS, and Windows. Its standard `depends` host list includes Linux AArch64 but does not provide an Android host triplet. An Android build therefore needs a deliberate NDK/Bionic port and dependency strategy; changing the compiler target to Android is not, by itself, a working port.

The first technical gate is to produce and run a minimal native binary linked against Android Bionic on an Android ARM64 device or emulator. Then progressively enable the Bitcoin Core dependencies and node executable. Do not package a Linux glibc binary and label it Android-compatible.

## Security and lifecycle requirements

- Keep RPC bound to localhost and use randomly generated credentials.
- Do not place RPC credentials in logs, UI text, source control, or exported intents.
- Do not expose RPC to Wi-Fi or cellular interfaces.
- Use a foreground service for long-running node operation, with a persistent notification and explicit start/stop controls.
- Handle Android process death, storage pressure, battery restrictions, and interrupted shutdown safely.
- Do not add wallet/private-key functionality in the first node release.

## Current repository state

The initial APK is only an honest UI/build scaffold. It does not contain Bitcoin Core and does not perform P2P networking, block download, validation, pruning, or RPC. Those controls must remain unavailable until a real Android-native node binary is built and tested.
