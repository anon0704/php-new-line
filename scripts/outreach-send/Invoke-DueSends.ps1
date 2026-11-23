# Run by the scheduled task every 10 minutes, 8:00-20:00: sends the queued emails and WhatsApps that are due.
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
Invoke-DueSends -WorkspaceDir $WorkspaceDir
try { & (Join-Path $PSScriptRoot 'Write-OutreachStatus.ps1') -WorkspaceDir $WorkspaceDir } catch { Write-Warning "Status file not written: $_" }
