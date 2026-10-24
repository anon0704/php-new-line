# Run by the scheduled task every 10 minutes, 9:00-20:00: sends the queued emails and WhatsApps that are due.
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
Invoke-DueSends -WorkspaceDir $WorkspaceDir
