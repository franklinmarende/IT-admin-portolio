<#
.SYNOPSIS  Self-test: runs the whole offline workflow in a temporary folder and checks the results.
.EXAMPLE   .\Test-Jml.ps1
#>
$ErrorActionPreference = 'Stop'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("jml-test-" + [guid]::NewGuid())
$failures = 0
function Check([bool]$Condition, [string]$Name) {
    if ($Condition) { Write-Host "PASS  $Name" -ForegroundColor Green }
    else { Write-Host "FAIL  $Name" -ForegroundColor Red; $script:failures++ }
}
function Directory { @(Import-Csv (Join-Path $tmp 'mock-directory.csv')) }
$quiet = @{ WarningAction = 'SilentlyContinue'; InformationAction = 'SilentlyContinue' }

& "$PSScriptRoot\New-Joiner.ps1" -OutputDir $tmp -WhatIf 6>$null
Check (-not (Test-Path (Join-Path $tmp 'mock-directory.csv'))) 'WhatIf changes nothing'

& "$PSScriptRoot\New-Joiner.ps1" -OutputDir $tmp @quiet 6>$null
Check ((Directory).Count -eq 4) 'Joiner creates 4 users'
& "$PSScriptRoot\New-Joiner.ps1" -OutputDir $tmp @quiet 6>$null
Check ((Directory).Count -eq 4) 'Joiner is safe to run twice'
$carol = Directory | Where-Object UserPrincipalName -eq 'carol.njeri@example.com'
Check ($carol.License -eq 'BusinessPremium') 'IT joiner gets the Premium licence'

& "$PSScriptRoot\Move-User.ps1" -OutputDir $tmp @quiet 6>$null
$amina = Directory | Where-Object UserPrincipalName -eq 'amina.otieno@example.com'
Check ($amina.Group -eq 'grp-programmes' -and $amina.JobTitle -eq 'Programme Finance Officer') 'Mover updates group and title'
Check ((Directory).Count -eq 4) 'Mover ignores unknown user'

& "$PSScriptRoot\Disable-Leaver.ps1" -OutputDir $tmp @quiet 6>$null
$carol = Directory | Where-Object UserPrincipalName -eq 'carol.njeri@example.com'
Check ($carol.Enabled -eq 'False' -and $carol.License -eq '' -and $carol.PreviousLicense -eq 'BusinessPremium') 'Leaver is disabled and unlicensed'
$brian = Directory | Where-Object UserPrincipalName -eq 'brian.mwangi@example.com'
Check ($brian.Enabled -eq 'True') 'Leaver with invalid handover is skipped'

$sample = Join-Path $tmp 'sample'
& "$PSScriptRoot\New-SampleData.ps1" -OutputDir $sample -Count 30 6>$null
& "$PSScriptRoot\Get-InactiveLicenseReport.ps1" -OutputDir $sample 6>$null
$report  = @(Import-Csv (Join-Path $sample 'inactive-licence-report.csv'))
$monthly = ($report | Measure-Object { [double]$_.MonthlyCost } -Sum).Sum
$annual  = ($report | Measure-Object { [double]$_.AnnualCost } -Sum).Sum
Check ($report.Count -gt 0) 'Report finds reclaimable licences'
Check ([math]::Abs($annual - 12 * $monthly) -lt 0.001) 'Annual savings equal 12 x monthly'

Remove-Item $tmp -Recurse -Force
if ($failures -gt 0) { Write-Host "$failures check(s) failed." -ForegroundColor Red; exit 1 }
Write-Host 'All checks passed.' -ForegroundColor Green
