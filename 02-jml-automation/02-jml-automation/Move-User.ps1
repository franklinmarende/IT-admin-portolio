<#
.SYNOPSIS  Mover: change department, job title and group for existing users.
.EXAMPLE   .\Move-User.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param([string]$InputPath, [string]$OutputDir)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'JmlLab.psm1') -Force
$config = Get-JmlConfig
$paths  = Get-JmlPaths -OutputDir $OutputDir
if (-not $InputPath) { $InputPath = Get-JmlDefaultInput 'movers.csv' }
if (-not (Test-Path $paths.Directory)) { throw 'No mock directory found. Run New-Joiner.ps1 first.' }

$users = @(Get-JmlDirectory $paths.Directory)
$moved = 0
foreach ($row in Import-Csv $InputPath) {
    $user = $users | Where-Object { $_.UserPrincipalName -eq $row.UserPrincipalName }
    if (-not $user) { Write-Warning "Not found: $($row.UserPrincipalName)"; continue }
    if (-not ($row.NewDepartment -and $row.NewJobTitle)) {
        Write-Warning "Missing fields for $($row.UserPrincipalName)"; continue
    }
    if ($user.Enabled -ne 'True') { Write-Warning "Account is disabled, skipped: $($user.UserPrincipalName)"; continue }
    if ($user.Department -eq $row.NewDepartment -and $user.JobTitle -eq $row.NewJobTitle) {
        Write-Warning "No change needed: $($user.UserPrincipalName)"; continue
    }
    $newGroup   = "grp-$($row.NewDepartment.ToLower())"
    $newLicence = Get-JmlLicenceFor $config $row.NewDepartment
    $change = "group $($user.Group) -> $newGroup, licence $($user.License) -> $newLicence, title '$($row.NewJobTitle)'"
    if ($PSCmdlet.ShouldProcess($user.UserPrincipalName, $change)) {
        $user.Department = $row.NewDepartment
        $user.JobTitle   = $row.NewJobTitle
        $user.Group      = $newGroup
        $user.License    = $newLicence
        Save-JmlDirectory $users $paths.Directory
        Write-JmlLog $paths.Log 'Mover' $user.UserPrincipalName $change
        Write-Host "Moved $($user.UserPrincipalName): $change"
        $moved++
    }
}
Write-Host "Done. $moved user(s) moved."
