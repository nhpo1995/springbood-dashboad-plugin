$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$taskHost = Join-Path $taskRoot 'openidea-host'
$taskOutput = Join-Path $taskRoot 'openidea-patches'
New-Item -ItemType Directory -Force $taskOutput | Out-Null
$taskIndex = Join-Path ([System.IO.Path]::GetTempPath()) ("openidea-export-" + [guid]::NewGuid().ToString('N'))
$taskPreviousIndex = $env:GIT_INDEX_FILE
try {
    # A private index includes new files without staging changes in the user's real index.
    $env:GIT_INDEX_FILE = $taskIndex
    & git -C $taskHost read-tree HEAD
    if ($LASTEXITCODE -ne 0) { throw 'Cannot initialize patch export index' }
    & git -C $taskHost add -A
    if ($LASTEXITCODE -ne 0) { throw 'Cannot collect host changes' }
    & git -C $taskHost diff --cached --binary "--output=$taskOutput/spring-boot-dashboard.patch"
    if ($LASTEXITCODE -ne 0) { throw 'Cannot export host patch' }
    $taskBase = & git -C $taskHost rev-parse HEAD
    Set-Content -LiteralPath "$taskOutput/base-commit.txt" -Value $taskBase -Encoding utf8
    Write-Output "Host patch: $taskOutput/spring-boot-dashboard.patch"
} finally {
    if ($taskPreviousIndex) { $env:GIT_INDEX_FILE = $taskPreviousIndex } else { Remove-Item Env:GIT_INDEX_FILE -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $taskIndex -ErrorAction SilentlyContinue
}
