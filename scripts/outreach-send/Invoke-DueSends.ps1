# Run by the scheduled task every 10 minutes, 8:00-20:00: sends the queued emails and WhatsApps that are due.
param([string]$WorkspaceDir)
$scheduled = -not $WorkspaceDir
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
Invoke-DueSends -WorkspaceDir $WorkspaceDir
try { & (Join-Path $PSScriptRoot 'Write-OutreachStatus.ps1') -WorkspaceDir $WorkspaceDir } catch { Write-Warning "Status file not written: $_" }
# A scheduled run from the main checkout takes merged fixes for the next run. Never waited on: a slow pull once held back every send.
$root = Join-Path $PSScriptRoot '..\..'
if ($scheduled -and (git -C $root branch --show-current) -eq 'main') {
    $env:GIT_TERMINAL_PROMPT = '0'; $env:GCM_INTERACTIVE = 'never'   # a hidden task never waits on a prompt
    Start-Process git -ArgumentList '-C', "`"$root`"", '-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=30', 'pull', '--ff-only', '--quiet' -WindowStyle Hidden
}
