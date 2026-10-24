# Run by the scheduled task every hour, 9:00 to midnight: pings Telegram while any send's result is unknown.
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'TimeoutPings.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
Send-TimeoutPings -WorkspaceDir $WorkspaceDir
