# Started by the reply desk: one headless run of its kind at a time, killed when its time is up, logged to <workspace>/logs.
param([Parameter(Mandatory)][ValidateSet('Reply', 'Opinion', 'Repair')][string]$Kind, [string]$Chat, [string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'ReplyDesk.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
$minutes = @{ Reply = 15; Opinion = 15; Repair = 90 }[$Kind]
try { $lock = [IO.File]::Open((Join-Path $WorkspaceDir "reply-run-$($Kind.ToLower()).lock"), 'OpenOrCreate', 'ReadWrite', 'None') } catch [IO.IOException] { return }
try {
    $stamp = (Get-SgNow).ToString('yyyyMMdd-HHmmss')
    $log = Join-Path (New-Item -ItemType Directory (Join-Path $WorkspaceDir 'logs') -Force) "reply-run-$($Kind.ToLower())-$stamp.log"
    if ($Kind -eq 'Repair') { $env:WAHA_URL = 'http://127.0.0.1:9' }   # nothing listens there, so a repair can message no one
    $env:BASH_DEFAULT_TIMEOUT_MS = 300000   # a send waits for the last reader
    $p = Start-Process (Get-Command claude).Source -ArgumentList (Get-RunArgs $Kind $Chat @($WorkspaceDir, (Get-SendSetting BRAND_DIR)) $stamp) -WorkingDirectory (Resolve-Path (Join-Path $PSScriptRoot '..\..')) -RedirectStandardOutput $log -RedirectStandardError "$log.err" -NoNewWindow -PassThru
    if (-not $p.WaitForExit($minutes * 60000)) { $p.Kill($true) }
    Add-Content -LiteralPath $log "exit: $(if ($p.HasExited) { $p.ExitCode } else { 'killed' })"
    if ($Kind -eq 'Repair') { git -C $PSScriptRoot pull --ff-only --quiet }   # a merged fix goes live at once
} finally { $lock.Dispose() }
