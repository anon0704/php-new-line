<#
.SYNOPSIS
    Gives one prospect its hook arm in the lane register and returns it (A, B+ or B-).
.DESCRIPTION
    Run by collateral-prep after it has looked for a negative public source. A prospect that already has an arm keeps it;
    otherwise -NegativeSourceFound gives B-, and without it the arm is the next of A and B+ by turn-taking. The script
    decides; no caller passes an arm.
#>
param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [switch]$NegativeSourceFound)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Register.psm1') -Force
Set-HookArm -LaneDir $LaneDir -Key $Key -NegativeSourceFound:$NegativeSourceFound
