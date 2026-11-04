param([switch]$SkipFrontend, [switch]$SkipBindings, [int]$Jobs = 8, [string]$HostPath = '')
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
if (-not $HostPath) { $HostPath = Join-Path $taskRoot 'openidea-host' }
$HostPath = (Resolve-Path -LiteralPath $HostPath).Path
if (-not (Test-Path -LiteralPath (Join-Path $HostPath 'src-tauri/Cargo.toml'))) { throw "Not an OpenIDEA host checkout: $HostPath" }
$taskMapped = $false
$taskOriginalEnv = @{}
foreach ($taskKey in @('CARGO_HOME','RUSTUP_HOME','PATH','CARGO_BUILD_JOBS','AWS_LC_SYS_CFLAGS')) {
    $taskOriginalEnv[$taskKey] = [Environment]::GetEnvironmentVariable($taskKey, 'Process')
}
$taskCargoHome = Join-Path $taskRoot '.tools/cargo'
# MSVC cannot resolve the long relative includes in aws-lc under this workspace path.
# A temporary drive alias shortens registry paths without changing dependency sources.
if ($IsWindows -and (Test-Path "$taskCargoHome/bin/cargo.exe") -and -not (Test-Path 'S:/')) {
    & subst.exe S: $taskRoot
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the temporary build drive alias' }
    $taskMapped = $true
    $taskCargoHome = 'S:/.tools/cargo'
    $taskAws = Get-ChildItem "$taskCargoHome/registry/src/*/aws-lc-sys-*" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($taskAws) {
        $env:AWS_LC_SYS_CFLAGS = "-I$($taskAws.FullName.Replace('\','/'))/aws-lc/crypto/fipsmodule/rand/entropy"
    }
}
if (Test-Path "$taskCargoHome/bin/cargo.exe") {
    $env:CARGO_HOME = $taskCargoHome
    $env:RUSTUP_HOME = Join-Path $taskRoot '.tools/rustup'
    $env:PATH = "$taskCargoHome/bin;$env:PATH"
}
$env:CARGO_BUILD_JOBS = "$Jobs"
Push-Location $HostPath
try {
    if (-not $SkipBindings) {
        & cargo test -p openidea --test export_bindings
        if ($LASTEXITCODE -ne 0) { throw 'Host/bindings build failed' }
    }
    if (-not $SkipFrontend) {
        & npx --yes pnpm@10 exec tsc --noEmit
        if ($LASTEXITCODE -ne 0) { throw 'Frontend type check failed' }
        & npx --yes pnpm@10 exec vite build
        if ($LASTEXITCODE -ne 0) { throw 'Frontend build failed' }
    }
    & cargo build -p openidea
    if ($LASTEXITCODE -ne 0) { throw 'Host executable build failed' }
} finally {
    Pop-Location
    if ($taskMapped) { & subst.exe S: /D }
    foreach ($taskKey in $taskOriginalEnv.Keys) { [Environment]::SetEnvironmentVariable($taskKey, $taskOriginalEnv[$taskKey], 'Process') }
}
