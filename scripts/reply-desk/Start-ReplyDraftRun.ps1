# Started by the reply desk: one headless reply-draft run at a time, killed after 25 minutes, logged to <workspace>/logs.
param([string]$WorkspaceDir, [int]$TimeoutMinutes = 25)
Import-Module (Join-Path $PSScriptRoot 'ReplyDesk.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
try { $lock = [IO.File]::Open((Join-Path $WorkspaceDir 'reply-draft-run.lock'), 'OpenOrCreate', 'ReadWrite', 'None') } catch [IO.IOException] { return }
try {
    $log = Join-Path (New-Item -ItemType Directory (Join-Path $WorkspaceDir 'logs') -Force) "reply-draft-$((Get-SgNow).ToString('yyyyMMdd-HHmmss')).log"
    $env:REPLY_DRAFT_HEADLESS = '1'
    $p = Start-Process (Get-Command claude).Source -ArgumentList (Get-ReplyDraftArgs @($WorkspaceDir, (Get-SendSetting BRAND_DIR))) -WorkingDirectory (Resolve-Path (Join-Path $PSScriptRoot '..\..')) -RedirectStandardOutput $log -RedirectStandardError "$log.err" -NoNewWindow -PassThru
    if (-not $p.WaitForExit($TimeoutMinutes * 60000)) { $p.Kill($true) }
    Add-Content -LiteralPath $log "exit: $(if ($p.HasExited) { $p.ExitCode } else { 'killed' })"
} finally { $lock.Dispose() }
