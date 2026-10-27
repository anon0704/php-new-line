# Not registered (owner, 2026-10-28): portal runs happen on request in an app session until hands-off submission is tested. Starts a headless Claude Code session that does the outreach-send skill's "portal run".
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'MorningReport.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
$repo = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$prompt = "Use the outreach-send skill to do a portal run for the workspace at $WorkspaceDir. Submit each due portal item one at a time from its portal-answers.md, stop and report on any CAPTCHA, sign-in page, unexpected page or guard refusal."
Push-Location $repo
# No permission-bypass flag here: the permission mode is whatever the owner set in her own Claude settings.
try { & (Get-Command claude).Source -p $prompt; if ($LASTEXITCODE -eq 0) { Set-LastRun -WorkspaceDir $WorkspaceDir -Name last-portal-run } } finally { Pop-Location }
