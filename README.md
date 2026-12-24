# Bitcoin Mobile Node

An Android ARM64 project targeting a real Bitcoin mainnet full-validation, pruned node.

## Target profile

- Android ABI: `arm64-v8a`
- Network: Bitcoin mainnet
- Validation: full consensus validation
- Storage: pruned node, initial target 10 GiB (`prune=10240`)
- Wallet: disabled initially
- RPC: localhost only

Pruning reduces retained disk usage; it does not eliminate the initial download and validation of historical blocks. A phone must remain powered, cooled, connected, and allowed to run for extended periods during initial synchronization.

## Languages

The app provides Simplified Chinese and English resources. It follows the Android system language by default and includes an in-app language switch.

## Build APK on GitHub

Pushes to `main` and `feature/**` run the Android workflow. You can also open the **Actions** tab and run **Android ARM64 APK** manually.

After a successful run:
1. Open the completed workflow run.
2. Find **Artifacts**.
3. Download `BitcoinMobileNode-debug-arm64`.
4. Extract the APK and install it on the Android device.

## Current engineering milestone

The APK now includes an Android NDK-built ARM64 JNI library linked against Bionic. CI verifies that the shared library is packaged and has an ARM64 ELF header. The app calls it and displays runtime information.

**This native probe is not Bitcoin Core.** It does not connect to Bitcoin peers, download blocks, validate transactions, prune chain data, or expose RPC.

## Bitcoin Core integration gate

Bitcoin Core's current dependency documentation lists glibc as a runtime dependency. Android uses Bionic, so the upstream Linux binary cannot be packaged as an Android executable. A maintained Android compatibility port is required before a secure mainnet node can be shipped. See [Android native port notes](docs/ANDROID_NODE_PORT.md).

## License

The Android application scaffold is MIT-licensed. Bitcoin Core remains a separate upstream project under its own MIT license; any vendored or modified upstream source must retain its notices.
