# Run by the scheduled task at 8:30 every day: WhatsApps the report chat yesterday's outreach report (not logged, not counted in the cap).
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'MorningReport.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
Send-MorningReport -WorkspaceDir $WorkspaceDir
