# Refreshes <WorkspaceDir>/call-tracker.csv and logs newly recorded calls. Run by the owner or at the end of a chain run.
param([string]$WorkspaceDir = $env:WORKSPACE_DIR)
Import-Module (Join-Path $PSScriptRoot 'CallTracker.psm1') -Force -DisableNameChecking
try { $r = Update-CallTracker -WorkspaceDir $WorkspaceDir } catch { Write-Host $_; exit 1 }
Write-Host "call-tracker.csv: $($r.Rows) rows ($($r.ByLane))"
$r.Notes | ForEach-Object { Write-Host "  $_" }
