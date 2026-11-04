param([string]$TestBinary = '', [string]$HostPath = '')
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
if (-not $HostPath) { $HostPath = Join-Path $taskRoot 'openidea-host' }
$HostPath = (Resolve-Path -LiteralPath $HostPath).Path
if (-not (Test-Path -LiteralPath (Join-Path $HostPath 'src-tauri/Cargo.toml'))) { throw "Not an OpenIDEA host checkout: $HostPath" }
$taskFixture = Join-Path $taskRoot 'openidea-plugin/fixtures/maven'
$taskLogs = Join-Path $taskRoot '.tools'
New-Item -ItemType Directory -Force $taskLogs | Out-Null
$taskListener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
$taskListener.Start()
$taskPort = $taskListener.LocalEndpoint.Port
$taskListener.Stop()
Push-Location $taskRoot
try {
    & mvn -q -f "$taskFixture/pom.xml" -DskipTests package
    if ($LASTEXITCODE -ne 0) { throw 'Fixture Maven build failed' }
    $taskArgs = @('-jar', "$taskFixture/target/dashboard-fixture-0.1.0.jar", "--server.port=$taskPort", '--spring.profiles.active=dashboard-test')
    $taskProcess = Start-Process java -ArgumentList $taskArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput "$taskLogs/fixture.stdout.log" -RedirectStandardError "$taskLogs/fixture.stderr.log"
    try {
        $taskReady = $false
        for ($taskAttempt = 0; $taskAttempt -lt 60; $taskAttempt++) {
            try {
                $taskHealth = Invoke-RestMethod "http://127.0.0.1:$taskPort/actuator/health" -TimeoutSec 1
                if ($taskHealth.status -eq 'UP') { $taskReady = $true; break }
            } catch { }
            if ($taskProcess.HasExited) { throw 'Fixture process exited before readiness; see .tools/fixture.stderr.log' }
            Start-Sleep -Milliseconds 500
        }
        if (-not $taskReady) { throw 'Fixture did not become healthy within 30 seconds' }
        if ((Invoke-RestMethod "http://127.0.0.1:$taskPort/hello") -ne 'dashboard-fixture') { throw 'Unexpected application response' }
        $env:SPRING_ACTUATOR_URL = "http://127.0.0.1:$taskPort/actuator"
        if ($TestBinary) {
            & $TestBinary --ignored running_spring_fixture --nocapture
        } else {
            $env:CARGO_HOME = Join-Path $taskRoot '.tools/cargo'
            $env:RUSTUP_HOME = Join-Path $taskRoot '.tools/rustup'
            $env:PATH = "$env:CARGO_HOME/bin;$env:PATH"
            & cargo test --manifest-path (Join-Path $HostPath 'Cargo.toml') -p ide-plugin --lib running_spring_fixture -- --ignored --nocapture
        }
        if ($LASTEXITCODE -ne 0) { throw 'Live Actuator integration test failed' }
        Write-Output 'Verified: real Spring Boot 4.0.5, profile, beans, mappings, properties and JVM memory.'
    } finally {
        if (-not $taskProcess.HasExited) { Stop-Process -Id $taskProcess.Id -Force }
        Remove-Item Env:SPRING_ACTUATOR_URL -ErrorAction SilentlyContinue
    }
} finally { Pop-Location }
