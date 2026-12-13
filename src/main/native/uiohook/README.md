# MacroBoard’s Windows keyboard hook

The Windows x64 prebuild uses [uiohook-napi-suppress 1.6.4](https://www.npmjs.com/package/@fainthit/uiohook-napi-suppress/v/1.6.4). It includes [libuiohook](https://github.com/kwhat/libuiohook), licensed under LGPL-3.0-or-later. The accompanying license files cover both components.

The patch in `scripts/native/uiohook-physical-keys.patch` passes Windows keyboard events marked as injected directly to the next hook. Physical key presses and releases continue through the trigger and suppression path.

The patch in `scripts/native/uiohook-scroll-trigger.patch` reports raw wheel deltas and lets MacroBoard block either physical vertical scroll direction. Injected wheel events pass straight through.

To rebuild, install the lockfile dependencies, download the official Node headers for your Node version, and use an MSYS2 UCRT64 GCC toolchain. Run `scripts/native/build-windows-hook.ps1` with `-CompilerBin` pointing to the UCRT64 bin directory, `-NodeSource` pointing to the extracted Node header root, and `-BuildDirectory` pointing to a scratch directory.
