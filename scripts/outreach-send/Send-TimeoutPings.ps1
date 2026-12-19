# Run by the scheduled task every hour, 9:00 to midnight: posts the hour's send report, and pings Telegram while any send's result is unknown.
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'TimeoutPings.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
try { Import-Module (Join-Path $PSScriptRoot 'SendNotice.psm1') -ErrorAction Stop; Send-HourlyReport -WorkspaceDir $WorkspaceDir } catch { Write-Warning "Hourly report not sent: $_" }
Send-TimeoutPings -WorkspaceDir $WorkspaceDir
