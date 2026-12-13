param(
    [Parameter(Mandatory)][string]$CompilerBin,
    [Parameter(Mandatory)][string]$NodeSource,
    [Parameter(Mandatory)][string]$BuildDirectory,
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$CompilerBin = (Resolve-Path -LiteralPath $CompilerBin).Path
$project = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
$dependency = Join-Path $project 'node_modules/@fainthit/uiohook-napi-suppress'
$package = Get-Content -LiteralPath (Join-Path $dependency 'package.json') -Raw | ConvertFrom-Json
if ($package.version -ne '1.6.4') { throw "The hook patch targets uiohook-napi-suppress 1.6.4." }

$node = (Get-Command node.exe).Source
$headers = (Resolve-Path -LiteralPath (Join-Path $NodeSource 'include/node')).Path
$work = (New-Item -Path $BuildDirectory -ItemType Directory -Force).FullName
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $project 'src/main/native/uiohook/prebuilds/win32-x64'
}
$output = (New-Item -Path $OutputDirectory -ItemType Directory -Force).FullName
$source = (New-Item -Path (Join-Path $work ('uiohook-' + [Guid]::NewGuid().ToString('N'))) -ItemType Directory).FullName
foreach ($name in 'libuiohook', 'src') { Copy-Item -LiteralPath (Join-Path $dependency $name) -Destination $source -Recurse }

function Invoke-BuildTool($program, $arguments) {
    & $program @arguments
    if ($LASTEXITCODE) { throw "$program failed with exit code $LASTEXITCODE" }
}

Push-Location -LiteralPath $source
$previousPath = $env:Path
try {
    $env:Path = $CompilerBin + [IO.Path]::PathSeparator + $previousPath
    Invoke-BuildTool git @('apply', (Join-Path $PSScriptRoot 'uiohook-physical-keys.patch'),
        (Join-Path $PSScriptRoot 'uiohook-scroll-trigger.patch'))

    $symbols = Invoke-BuildTool (Join-Path $CompilerBin 'objdump.exe') @('-p', $node) |
        ForEach-Object {
            if ($_ -match '^\s*\[\s*\d+\]\s+\+base\[\s*\d+\]\s+[0-9a-f]+\s+((?:napi|uv)_[A-Za-z0-9_]+)\s*$') {
                $Matches[1]
            }
        }
    if ($symbols -notcontains 'napi_create_function' -or $symbols -notcontains 'uv_mutex_lock') {
        throw 'Could not find the Node-API and libuv exports in node.exe.'
    }
    @('LIBRARY node.exe', 'EXPORTS') + @($symbols) | Set-Content -LiteralPath 'node.def' -Encoding ascii
    Invoke-BuildTool (Join-Path $CompilerBin 'dlltool.exe') @('--input-def', 'node.def', '--output-delaylib', 'node-delay.a')

    $binary = Join-Path $output 'uiohook.napi.node'
    Invoke-BuildTool (Join-Path $CompilerBin 'gcc.exe') @(
        '-m64', '-O2', '-shared', '-static-libgcc', '-D_WIN32_WINNT=0x0600',
        '-I', $headers, '-I', 'libuiohook/include', '-I', 'libuiohook/src',
        'src/lib/addon.c', 'src/lib/napi_helpers.c', 'src/lib/uiohook_worker.c',
        'libuiohook/src/logger.c', 'libuiohook/src/windows/input_helper.c',
        'libuiohook/src/windows/input_hook.c', 'libuiohook/src/windows/post_event.c',
        'libuiohook/src/windows/system_properties.c',
        (Join-Path $PSScriptRoot 'node-delay-load.c'), 'node-delay.a',
        '-ldelayimp', '-luser32', '-ladvapi32', '-o', $binary
    )
    Get-Item -LiteralPath $binary
} finally {
    $env:Path = $previousPath
    Pop-Location
}
