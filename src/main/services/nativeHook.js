'use strict';

const path = require('node:path');

const windowsPhysicalKeys = process.platform === 'win32' && process.arch === 'x64';
const prebuildOverride = '@FAINTHIT/UIOHOOK_NAPI_SUPPRESS_PREBUILD';

function loadNativeHook() {
  if (!windowsPhysicalKeys) return require('@fainthit/uiohook-napi-suppress');

  // node-gyp-build lets the package keep its JS API and load our Windows prebuild.
  const previous = process.env[prebuildOverride];
  process.env[prebuildOverride] = path.join(__dirname, '..', 'native', 'uiohook');
  try {
    return require('@fainthit/uiohook-napi-suppress');
  } finally {
    if (previous === undefined) delete process.env[prebuildOverride];
    else process.env[prebuildOverride] = previous;
  }
}

module.exports = { loadNativeHook, windowsPhysicalKeys };
