<#
.SYNOPSIS  Joiner: create users from a CSV in the offline mock directory.
.EXAMPLE   .\New-Joiner.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param([string]$InputPath, [string]$OutputDir)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'JmlLab.psm1') -Force
$config = Get-JmlConfig
$paths  = Get-JmlPaths -OutputDir $OutputDir
if (-not $InputPath) { $InputPath = Get-JmlDefaultInput 'joiners.csv' }

$users = @(Get-JmlDirectory $paths.Directory)
$created = 0
foreach ($row in Import-Csv $InputPath) {
    if (-not ($row.FirstName -and $row.LastName -and $row.Department)) {
        Write-Warning "Skipped a row with missing fields: '$($row.FirstName) $($row.LastName)'"
        continue
    }
    $upn = "$(ConvertTo-JmlAlias $row.FirstName $row.LastName)@$($config.domain)"
    if ($users | Where-Object { $_.UserPrincipalName -eq $upn }) {
        Write-Warning "Skipped, already exists: $upn"
        continue
    }
    $licence = Get-JmlLicenceFor $config $row.Department
    if ($PSCmdlet.ShouldProcess($upn, "Create user, licence $licence, group grp-$($row.Department.ToLower())")) {
        $users += New-JmlUserRecord @{
            UserPrincipalName = $upn
            DisplayName       = "$($row.FirstName) $($row.LastName)"
            Department        = $row.Department
            JobTitle          = $row.JobTitle
            Group             = "grp-$($row.Department.ToLower())"
            License           = $licence
            Enabled           = 'True'
            Created           = Get-Date -Format 'yyyy-MM-dd'
        }
        Save-JmlDirectory $users $paths.Directory
        Write-JmlLog $paths.Log 'Joiner' $upn "licence=$licence"
        Write-Host "Created $upn ($licence)"
        $created++
    }
}
Write-Host "Done. $created user(s) created."
