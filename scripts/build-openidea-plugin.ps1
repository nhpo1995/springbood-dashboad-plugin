param([switch]$SkipBuild)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$taskCargo = Join-Path $taskRoot '.tools/cargo'
if (Test-Path "$taskCargo/bin/cargo.exe") {
    $env:CARGO_HOME = $taskCargo
    $env:RUSTUP_HOME = Join-Path $taskRoot '.tools/rustup'
    $env:PATH = "$taskCargo/bin;$env:PATH"
}
Push-Location $taskRoot
try {
    if (-not $SkipBuild) {
        & cargo build --manifest-path openidea-plugin/Cargo.toml --target wasm32-wasip2 --release --locked
        if ($LASTEXITCODE -ne 0) { throw 'WASM build failed' }
    }
    $taskDist = Join-Path $taskRoot 'openidea-plugin/dist'
    New-Item -ItemType Directory -Force $taskDist | Out-Null
    Copy-Item 'openidea-plugin/target/wasm32-wasip2/release/openidea_spring_boot_dashboard.wasm' "$taskDist/plugin.wasm"
    $taskPackage = Join-Path $taskDist 'spring-boot-dashboard'
    New-Item -ItemType Directory -Force "$taskPackage/dist" | Out-Null
    Copy-Item openidea-plugin/plugin.toml,LICENSE $taskPackage
    Copy-Item "$taskDist/plugin.wasm" "$taskPackage/dist/plugin.wasm"
    Compress-Archive -Path "$taskPackage/*" -DestinationPath "$taskDist/spring-boot-dashboard.zip" -Force
    Write-Output "Plugin package: $taskDist/spring-boot-dashboard.zip"
} finally { Pop-Location }
