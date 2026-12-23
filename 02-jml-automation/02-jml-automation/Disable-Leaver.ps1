<#
.SYNOPSIS  Leaver: disable the account, remove group and licence, record handover.
.EXAMPLE   .\Disable-Leaver.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param([string]$InputPath, [string]$OutputDir)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'JmlLab.psm1') -Force
$paths = Get-JmlPaths -OutputDir $OutputDir
if (-not $InputPath) { $InputPath = Get-JmlDefaultInput 'leavers.csv' }
if (-not (Test-Path $paths.Directory)) { throw 'No mock directory found. Run New-Joiner.ps1 first.' }

$users = @(Get-JmlDirectory $paths.Directory)
$done = 0
foreach ($row in Import-Csv $InputPath) {
    $user = $users | Where-Object { $_.UserPrincipalName -eq $row.UserPrincipalName }
    if (-not $user) { Write-Warning "Not found: $($row.UserPrincipalName)"; continue }
    if ($user.Enabled -ne 'True') { Write-Warning "Already disabled: $($user.UserPrincipalName)"; continue }
    $handover = $users | Where-Object { $_.UserPrincipalName -eq $row.HandoverTo -and $_.Enabled -eq 'True' }
    if (-not $handover) {
        Write-Warning "Skipped $($user.UserPrincipalName): handover person '$($row.HandoverTo)' is missing or disabled"
        continue
    }
    $change = "disable, remove group $($user.Group) and licence $($user.License), hand over to $($row.HandoverTo)"
    if ($PSCmdlet.ShouldProcess($user.UserPrincipalName, $change)) {
        $user.PreviousGroup   = $user.Group
        $user.PreviousLicense = $user.License
        $user.Group      = ''
        $user.License    = ''
        $user.Enabled    = 'False'
        $user.LeaverDate = Get-Date -Format 'yyyy-MM-dd'
        $user.HandoverTo = $row.HandoverTo
        Save-JmlDirectory $users $paths.Directory
        Write-JmlLog $paths.Log 'Leaver' $user.UserPrincipalName $change
        Write-Host "Offboarded $($user.UserPrincipalName)"
        $done++
    }
}
Write-Host "Done. $done user(s) offboarded."
