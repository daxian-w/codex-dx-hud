$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot
$evidence = Join-Path $repoRoot ('.build\exit-trace-test\' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $evidence -Force
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$probe = Join-Path $evidence 'ExitDiagnosticProbe.exe'
& $compiler /nologo /target:exe /reference:System.Windows.Forms.dll /out:$probe (Join-Path $PSScriptRoot 'tests\ExitDiagnosticProbe.cs') (Join-Path $repoRoot 'src\DiagnosticLog.cs')
if ($LASTEXITCODE -ne 0) { throw 'Probe compilation failed.' }
& $probe $evidence
if ($LASTEXITCODE -ne 7) { throw 'Unexpected probe exit code.' }
$text = (Get-ChildItem $evidence -Filter '*.log' | Get-Content) -join "`n"
foreach ($required in @('test-exception', 'InvalidOperationException', 'ThrowSensitive', 'reason=test-normal', 'process-exit', 'code=7', 'hex=0x00000007')) {
    if (-not $text.Contains($required)) { throw "Missing exit evidence: $required" }
}
if ($text.Contains('SECRET_SENTINEL') -or $text.Contains($repoRoot)) { throw 'Exception log leaked sensitive content or source path.' }
Write-Host 'PASS exception metadata, message/path exclusion, exit reason and final process exit code.'
exit 0
