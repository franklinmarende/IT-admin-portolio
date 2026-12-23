<#
.SYNOPSIS  Find licensed accounts that are inactive or disabled, and calculate savings.
.EXAMPLE   .\Get-InactiveLicenseReport.ps1 -InactiveDays 60
#>
[CmdletBinding()]
param([int]$InactiveDays, [datetime]$AsOf = (Get-Date), [string]$OutputDir)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'JmlLab.psm1') -Force
$config = Get-JmlConfig
$paths  = Get-JmlPaths -OutputDir $OutputDir
if (-not $PSBoundParameters.ContainsKey('InactiveDays')) { $InactiveDays = $config.inactiveDays }
if (-not (Test-Path $paths.Directory)) { throw 'No mock directory found. Run New-Joiner.ps1 or New-SampleData.ps1 first.' }

$culture = [Globalization.CultureInfo]::InvariantCulture
$rows = @()
foreach ($user in Get-JmlDirectory $paths.Directory) {
    if (-not $user.License) { continue }
    $price = $config.licences.PSObject.Properties[$user.License]
    if (-not $price) { Write-Warning "No price for licence '$($user.License)' ($($user.UserPrincipalName))"; continue }
    $reference = if ($user.LastSignIn) { $user.LastSignIn } else { $user.Created }
    $days = ($AsOf.Date - [datetime]::ParseExact($reference, 'yyyy-MM-dd', $culture)).Days
    $reason = $null
    if     ($user.Enabled -ne 'True')  { $reason = 'Disabled account still licensed' }
    elseif ($days -ge $InactiveDays)   { $reason = if ($user.LastSignIn) { 'No sign-in within threshold' } else { 'Never signed in' } }
    if ($reason) {
        $monthly = [double]$price.Value.monthlyCost
        $rows += [pscustomobject]@{
            UserPrincipalName = $user.UserPrincipalName
            Department        = $user.Department
            License           = $user.License
            Reason            = $reason
            DaysInactive      = $days
            MonthlyCost       = $monthly
            AnnualCost        = $monthly * 12
        }
    }
}
$rows | Sort-Object DaysInactive -Descending | Export-Csv $paths.Report -NoTypeInformation -Encoding UTF8
$summary = @($rows | Group-Object License | ForEach-Object {
    [pscustomobject]@{
        License = $_.Name; Users = $_.Count
        MonthlySavings = ($_.Group | Measure-Object MonthlyCost -Sum).Sum
        AnnualSavings  = ($_.Group | Measure-Object AnnualCost  -Sum).Sum
    }
})
$summary | Export-Csv $paths.Summary -NoTypeInformation -Encoding UTF8

$totalMonthly = ($rows | Measure-Object MonthlyCost -Sum).Sum
Write-Host ("Threshold: {0} days. Licences to reclaim: {1}. Savings: {2:N2} per month, {3:N2} per year." -f $InactiveDays, $rows.Count, $totalMonthly, ($totalMonthly * 12))
Write-Host "Report: $($paths.Report)"
