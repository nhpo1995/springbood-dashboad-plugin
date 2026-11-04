param([string]$HostPath = '', [int]$Jobs = 8)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
if (-not $HostPath) { $HostPath = Join-Path $taskRoot '../openidea' }
$HostPath = (Resolve-Path -LiteralPath $HostPath).Path
$taskConfig = Join-Path $HostPath 'src-tauri/tauri.spring-dashboard.conf.json'
if (-not (Test-Path -LiteralPath $taskConfig)) { throw "Custom host configuration not found: $taskConfig" }
$taskOriginalEnv = @{}
foreach ($taskKey in @('CARGO_HOME','RUSTUP_HOME','PATH','CARGO_BUILD_JOBS','AWS_LC_SYS_CFLAGS','OPENIDEA_BUILD')) {
    $taskOriginalEnv[$taskKey] = [Environment]::GetEnvironmentVariable($taskKey, 'Process')
}
$taskMapped = $false
Push-Location $HostPath
try {
    $taskCargoHome = Join-Path $taskRoot '.tools/cargo'
    if ($IsWindows -and (Test-Path "$taskCargoHome/bin/cargo.exe") -and -not (Test-Path 'S:/')) {
        & subst.exe S: $taskRoot
        if ($LASTEXITCODE -ne 0) { throw 'Could not create the temporary build drive alias' }
        $taskMapped = $true
        $taskCargoHome = 'S:/.tools/cargo'
    }
    if (Test-Path "$taskCargoHome/bin/cargo.exe") {
        $env:CARGO_HOME = $taskCargoHome
        $env:RUSTUP_HOME = Join-Path $taskRoot '.tools/rustup'
        $env:PATH = "$taskCargoHome/bin;$env:PATH"
        $taskAws = Get-ChildItem "$taskCargoHome/registry/src/*/aws-lc-sys-*" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($taskAws) { $env:AWS_LC_SYS_CFLAGS = "-I$($taskAws.FullName.Replace('\','/'))/aws-lc/crypto/fipsmodule/rand/entropy" }
    }
    $env:CARGO_BUILD_JOBS = "$Jobs"
    $env:OPENIDEA_BUILD = 'spring-dashboard-0135'
    & npx --yes pnpm@10 tauri build --bundles nsis --no-sign --config src-tauri/tauri.spring-dashboard.conf.json
    if ($LASTEXITCODE -ne 0) { throw 'Custom Windows host packaging failed' }
    $taskArtifacts = @(Get-ChildItem -LiteralPath (Join-Path $HostPath 'target/release/bundle/nsis') -Filter '*spring*.exe')
    if (-not $taskArtifacts.Count) { throw 'Build returned successfully but no custom NSIS installer was found' }
    foreach ($taskArtifact in $taskArtifacts) { Get-FileHash -LiteralPath $taskArtifact.FullName -Algorithm SHA256 }
    $taskPlugin = Join-Path $taskRoot 'openidea-plugin/dist/spring-boot-dashboard.zip'
    if (Test-Path -LiteralPath $taskPlugin) { Get-FileHash -LiteralPath $taskPlugin -Algorithm SHA256 }
} finally {
    Pop-Location
    if ($taskMapped) { & subst.exe S: /D }
    foreach ($taskKey in $taskOriginalEnv.Keys) { [Environment]::SetEnvironmentVariable($taskKey, $taskOriginalEnv[$taskKey], 'Process') }
}
