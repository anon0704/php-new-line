# Run by the scheduled task every 10 minutes, 8:00-20:00: sends the queued emails and WhatsApps that are due.
param([string]$WorkspaceDir)
$scheduled = -not $WorkspaceDir
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
$log = Join-Path $PSScriptRoot '..\..\.local\status\send-run.log'
$note = { param($s) if ($scheduled) { try { Add-Content -LiteralPath $log ('{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $s) } catch { } } }
if ($scheduled -and (Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 1MB) { Set-Content -LiteralPath $log (Get-Content -LiteralPath $log -Tail 2000) }
& $note 'start'
Invoke-DueSends -WorkspaceDir $WorkspaceDir 6>&1 | ForEach-Object { & $note $_; if ($_ -isnot [Management.Automation.InformationRecord]) { $_ } }
& $note 'sends done'
try { & (Join-Path $PSScriptRoot 'Write-OutreachStatus.ps1') -WorkspaceDir $WorkspaceDir } catch { Write-Warning "Status file not written: $_" }
& $note 'status written'
# This task runs without any Claude session, so it also restarts a dead refill loop and, hourly, tells the owner what is wrong.
if ($scheduled) {
    Get-ChildItem (Join-Path $PSScriptRoot '..\..\.local') -Directory -Filter 'chain-run*' -EA SilentlyContinue | % { try { & (Join-Path $PSScriptRoot '..\chain\Restart-ChainLoop.ps1') -StateDir $_.FullName } catch { Write-Warning "Refill loop not checked: $_" } }
    if ((Get-Date).Minute -lt 10) { try { & (Join-Path $PSScriptRoot 'Watch-Sends.ps1') -WorkspaceDir $WorkspaceDir -Alert | Out-Null } catch { Write-Warning "Watch not run: $_" } }
    & $note 'end'
}
# A scheduled run from the main checkout takes merged fixes for the next run. Never waited on: a slow pull once held back every send.
$root = Join-Path $PSScriptRoot '..\..'
if ($scheduled -and (git -C $root branch --show-current) -eq 'main') {
    $env:GIT_TERMINAL_PROMPT = '0'; $env:GCM_INTERACTIVE = 'never'   # a hidden task never waits on a prompt
    Start-Process git -ArgumentList '-C', "`"$root`"", '-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=30', 'pull', '--ff-only', '--quiet' -WindowStyle Hidden
}
