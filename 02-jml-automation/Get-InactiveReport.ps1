# Finds licensed accounts with no sign-in for N days, using SIMULATED sample data.
[CmdletBinding()]
param(
    [int]$Days = 90,
    [decimal]$MonthlyPrice = 22,          # assumed USD per licence; replace with your source
    [datetime]$AsOf = (Get-Date)
)
$ErrorActionPreference = 'Stop'
$cutoff = $AsOf.AddDays(-$Days)
$report = @(Import-Csv (Join-Path $PSScriptRoot 'signins-sample.csv') | Where-Object {
    $_.Licence -and (-not $_.LastSignIn -or [datetime]$_.LastSignIn -lt $cutoff)
} | Select-Object UserPrincipalName, Licence, LastSignIn,
    @{ n = 'AnnualSavingUSD'; e = { $MonthlyPrice * 12 } })

$outDir = Join-Path $PSScriptRoot 'exports'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory $outDir | Out-Null }
$report | Export-Csv (Join-Path $outDir 'reclamation-report.csv') -NoTypeInformation
$report | Format-Table -AutoSize
"$($report.Count) licences to review; potential annual saving: USD $($report.Count * $MonthlyPrice * 12)"
