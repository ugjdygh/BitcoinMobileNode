# Bitcoin Mobile Node

An Android ARM64 project targeting a real Bitcoin mainnet full-validation, pruned node.

## First target profile

- Android ABI: `arm64-v8a`
- Network: Bitcoin mainnet
- Validation: full consensus validation
- Storage: pruned node, initial target 10 GiB (`prune=10240`)
- Wallet: disabled initially
- RPC: localhost only

**Important:** pruning reduces retained disk usage; it does not eliminate the initial download and validation of historical blocks. A phone must remain powered, cooled, connected, and allowed to run for extended periods during initial synchronization.

## Build APK on GitHub

Every push to `main` runs the Android workflow. You can also open the **Actions** tab and run **Android ARM64 APK** manually.

After a successful run:
1. Open the completed workflow run.
2. Find **Artifacts**.
3. Download `BitcoinMobileNode-debug-arm64`.
4. Extract the APK and install it on the Android device.

The debug APK targets ARM64. It is currently an application scaffold, not a functioning Bitcoin node.

## Current milestone

This first commit establishes the Android project and cloud APK build. The app deliberately reports that the native node engine is not installed. It does not fake synchronization or claim to validate blocks.

## Next milestone: native engine feasibility

Bitcoin Core does not publish an official Android build target. Its normal cross-compilation targets include Linux AArch64, not Android. We must validate a native Android NDK/Bionic build path before implementing node controls. See [Android native port notes](docs/ANDROID_NODE_PORT.md).

## License

The Android application scaffold is MIT-licensed. Bitcoin Core remains a separate upstream project under its own MIT license; any vendored or modified upstream source must retain its notices.
