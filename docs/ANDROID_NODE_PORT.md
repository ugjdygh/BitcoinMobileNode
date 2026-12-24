# Android native Bitcoin Core integration

## Target profile

- Device ABI: `arm64-v8a` (AArch64; used by current MediaTek Dimensity devices)
- Chain: Bitcoin mainnet
- Validation mode: full consensus validation
- Storage mode: pruned node, initial target 10 GiB (`prune=10240`)
- Wallet: disabled for the first node milestone
- RPC: loopback only; never bind RPC to a public interface

A pruned node still downloads and validates the blockchain from genesis. Pruning limits retained block data; it does not remove the initial synchronization workload.

## Stage 2, gate A: Android Bionic proof

The app now builds a tiny JNI shared library with the Android NDK for `arm64-v8a`. It is linked against Android's Bionic C library and loaded by the Activity. The screen reports the runtime ABI and kernel information. This verifies the app's native loading path only; it is not Bitcoin Core.

The CI job checks that the APK contains `lib/arm64-v8a/libbionic_probe.so` and inspects its ELF header. The next device check is to install the APK on a physical ARM64 Android phone and confirm that the native test reports `arm64-v8a`.

## Stage 2, gate B: Bitcoin Core port

Do not copy a Linux `bitcoind` into the APK. It is linked for glibc, whereas Android uses Bionic.

The current Bitcoin Core dependency documentation lists glibc as a runtime dependency. Therefore a current upstream release is not a drop-in Android build. A maintained Android-specific compatibility port is required, including the dependency graph, build configuration, runtime behavior, and regression testing. The old community Android build recipe is useful historical evidence but is not sufficient proof of compatibility or security for a current mainnet node.

The official download page currently lists Bitcoin Core 32.1. Before selecting and porting that release, pin its source tag and verify the signed release checksums. Do not silently fall back to an old Android fork for mainnet validation.

## Security and lifecycle requirements

- Keep RPC bound to localhost and use randomly generated credentials.
- Do not place RPC credentials in logs, UI text, source control, or exported intents.
- Do not expose RPC to Wi-Fi or cellular interfaces.
- Use a foreground service for long-running node operation, with a persistent notification and explicit start/stop controls.
- Handle Android process death, storage pressure, battery restrictions, and interrupted shutdown safely.
- Do not add wallet/private-key functionality in the first node release.

## Current repository state

The app has Chinese and English resources, an in-app language switch, and a verified-by-CI Android ARM64 native probe. Bitcoin Core itself is not yet integrated. P2P networking, block download, consensus validation, pruning, and RPC remain unavailable and must not be represented as working.
