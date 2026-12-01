[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$MonitorPath,
    [string]$LogPath = (Join-Path $env:LOCALAPPDATA 'CodexRateMonitor\logs\process-observer.log')
)
$ErrorActionPreference = 'Stop'
$executable = (Resolve-Path -LiteralPath $MonitorPath).Path
$null = New-Item -ItemType Directory -Path (Split-Path $LogPath) -Force
function Write-Observation([string]$message) {
    Add-Content -LiteralPath $LogPath -Encoding UTF8 -Value ([DateTimeOffset]::Now.ToString('o') + ' ' + $message)
}
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MonitorJobProbe {
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern bool IsProcessInJob(IntPtr process, IntPtr job, out bool inside);
}
'@
$self = [Diagnostics.Process]::GetCurrentProcess()
$inside = $false
if (-not [MonitorJobProbe]::IsProcessInJob($self.Handle, [IntPtr]::Zero, [ref]$inside)) {
    throw 'Cannot query observer job membership.'
}
Write-Observation "observer-start pid=$PID in_job=$inside"
if ($inside) { throw 'Observer must be launched independently through Win32_Process.Create.' }
$child = $null
try {
    $start = [Diagnostics.ProcessStartInfo]::new($executable)
    $start.WorkingDirectory = Split-Path $executable
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $child = [Diagnostics.Process]::Start($start)
    $inside = $false
    $queried = [MonitorJobProbe]::IsProcessInJob($child.Handle, [IntPtr]::Zero, [ref]$inside)
    Write-Observation "monitor-start pid=$($child.Id) job_query=$queried in_job=$inside"
    # Hold the process handle: exit code survives even after the PID disappears.
    $child.WaitForExit()
    $exitCode = $child.ExitCode
    $hex = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$exitCode), 0).ToString('X8')
    Write-Observation "monitor-exit pid=$($child.Id) code=$exitCode hex=0x$hex"
} catch {
    # Deliberately omit exception message, command line and environment values.
    Write-Observation "observer-error type=$($_.Exception.GetType().FullName)"
    throw
} finally {
    if ($null -ne $child) { $child.Dispose() }
}
# Passive observer only. No restart loop and no termination of other processes.
