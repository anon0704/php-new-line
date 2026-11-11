<#
.SYNOPSIS
    Gives one prospect its hook arm in the lane register and returns it (A, B+ or B-). The only writer of hook_arm.
.DESCRIPTION
    Run by collateral-prep after it has looked for a negative public source. A prospect that already has an arm keeps it;
    otherwise -NegativeSourceFound gives B- (refused once the prospect has an approval or is past pack-ready); else with
    -PositiveFactFound the arm is the next of A and B+ by turn-taking; else A. The script decides; no caller passes an arm.
    -Migrate (one-off, no -Key): a legacy 'B' becomes 'B+', and a prospect with no arm that is pack-ready or further, or has a
    send-queue or send-log row, gets 'A'. Returns the counts only.
#>
[CmdletBinding(DefaultParameterSetName = 'One')]
param(
    [Parameter(Mandatory)][string]$LaneDir,
    [Parameter(Mandatory, ParameterSetName = 'One')][string]$Key,
    [Parameter(ParameterSetName = 'One')][switch]$NegativeSourceFound,
    [Parameter(ParameterSetName = 'One')][switch]$PositiveFactFound,
    [Parameter(Mandatory, ParameterSetName = 'Migrate')][switch]$Migrate
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Register.psm1') -Force
if ($Migrate) { Update-LegacyHookArms -LaneDir $LaneDir } else { Set-HookArm -LaneDir $LaneDir -Key $Key -NegativeSourceFound:$NegativeSourceFound -PositiveFactFound:$PositiveFactFound }
