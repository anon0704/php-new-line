# Run by the scheduled task every minute: records new WhatsApp replies, starts the run that answers them, reports each exchange and watches for faults.
# One run at a time: a second run that starts while the first is going exits at once.
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'ReplyDesk.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
try { $lock = [IO.File]::Open((Join-Path $WorkspaceDir 'reply-desk.lock'), 'OpenOrCreate', 'ReadWrite', 'None') } catch [IO.IOException] { return }
try { Invoke-ReplyDesk -WorkspaceDir $WorkspaceDir } finally { $lock.Dispose() }
