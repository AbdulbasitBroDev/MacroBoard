'use strict';

const path = require('node:path');

const windowsPhysicalKeys = process.platform === 'win32' && process.arch === 'x64';
const prebuildOverride = '@FAINTHIT/UIOHOOK_NAPI_SUPPRESS_PREBUILD';

function loadNativeHook() {
  if (!windowsPhysicalKeys) return require('@fainthit/uiohook-napi-suppress');

  // node-gyp-build lets the package keep its JS API and load our Windows prebuild.
  const previous = process.env[prebuildOverride];
  const root = path.join(__dirname, '..', 'native', 'uiohook');
  process.env[prebuildOverride] = root;
  try {
    const mod = require('@fainthit/uiohook-napi-suppress');
    const binding = require(path.join(root, 'prebuilds', 'win32-x64', 'uiohook.napi.node'));
    return { ...mod, setWheelSuppressMask: binding.setWheelSuppressMask };
  } finally {
    if (previous === undefined) delete process.env[prebuildOverride];
    else process.env[prebuildOverride] = previous;
  }
}

module.exports = { loadNativeHook, windowsPhysicalKeys };
