<#
.SYNOPSIS  Generate a repeatable sample directory (clearly fake) to demo the licence report.
.NOTES     Replaces the mock directory, so it refuses to run if one exists unless -Force is used.
#>
[CmdletBinding()]
param([int]$Count = 30, [string]$OutputDir, [switch]$Force)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'JmlLab.psm1') -Force
$config = Get-JmlConfig
$paths  = Get-JmlPaths -OutputDir $OutputDir
if ((Test-Path $paths.Directory) -and -not $Force) {
    throw "A mock directory already exists at $($paths.Directory). Use -Force to replace it."
}
$null = Get-Random -SetSeed 42
$first = 'Amina','Brian','Carol','David','Esther','Felix','Grace','Hassan','Irene','James','Kevin','Lucy'
$last  = 'Otieno','Mwangi','Njeri','Kiptoo','Wanjiru','Omondi','Achieng','Mutua','Kamau','Barasa','Chebet','Odhiambo'
$depts = 'Finance','Programmes','IT'
$today = Get-Date
$users = @(); $seen = @{}
while ($users.Count -lt $Count) {
    $f = $first | Get-Random; $l = $last | Get-Random
    $upn = "$(ConvertTo-JmlAlias $f $l)@$($config.domain)"
    if ($seen.ContainsKey($upn)) { continue }
    $seen[$upn] = $true
    $dept = $depts | Get-Random
    $licence = Get-JmlLicenceFor $config $dept
    $roll = Get-Random -Maximum 100
    $enabled = 'True'; $lastSignIn = ''; $created = $today.AddDays(-(Get-Random -Minimum 200 -Maximum 700))
    if     ($roll -lt 15) { $enabled = 'False'; $lastSignIn = $today.AddDays(-(Get-Random -Minimum 100 -Maximum 200)).ToString('yyyy-MM-dd') }
    elseif ($roll -lt 35) { $lastSignIn = $today.AddDays(-(Get-Random -Minimum 95 -Maximum 200)).ToString('yyyy-MM-dd') }
    elseif ($roll -lt 40) { $created = $today.AddDays(-(Get-Random -Minimum 100 -Maximum 150)) }
    elseif ($roll -lt 45) { $licence = ''; $lastSignIn = $today.AddDays(-(Get-Random -Minimum 0 -Maximum 60)).ToString('yyyy-MM-dd') }
    else                  { $lastSignIn = $today.AddDays(-(Get-Random -Minimum 0 -Maximum 60)).ToString('yyyy-MM-dd') }
    $users += New-JmlUserRecord @{
        UserPrincipalName = $upn; DisplayName = "$f $l"; Department = $dept
        JobTitle = 'Staff'; Group = "grp-$($dept.ToLower())"; License = $licence
        Enabled = $enabled; Created = $created.ToString('yyyy-MM-dd'); LastSignIn = $lastSignIn
    }
}
Save-JmlDirectory $users $paths.Directory
Write-Host "Wrote $Count sample users to $($paths.Directory)"
