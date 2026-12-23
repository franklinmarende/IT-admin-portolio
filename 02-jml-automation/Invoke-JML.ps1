<#
Offline Joiner-Mover-Leaver simulator. No Microsoft account needed.
  .\Invoke-JML.ps1 -Action Joiner -WhatIf
  .\Invoke-JML.ps1 -Action Mover
  .\Invoke-JML.ps1 -Action Leaver
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][ValidateSet('Joiner','Mover','Leaver')][string]$Action,
    [string]$InputPath,
    [string]$Domain = 'example.com'
)
$ErrorActionPreference = 'Stop'
if (-not $InputPath) { $InputPath = Join-Path $PSScriptRoot "$($Action.ToLower())s.csv" }
$outDir    = Join-Path $PSScriptRoot 'exports'
$directory = Join-Path $outDir 'directory.csv'
$log       = Join-Path $outDir 'jml-log.csv'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory $outDir -WhatIf:$false | Out-Null }

$users = @()
if (Test-Path $directory) { $users = @(Import-Csv $directory) }
$done = 0; $skipped = 0

foreach ($row in Import-Csv $InputPath) {
    if ($Action -eq 'Joiner') {
        $alias = "$($row.FirstName).$($row.LastName)".ToLower() -replace '[^a-z.]', ''
        $upn = "$alias@$Domain"
    } else { $upn = $row.UserPrincipalName }
    $user = $users | Where-Object { $_.UserPrincipalName -eq $upn }

    $problem = $null
    if ($Action -eq 'Joiner') {
        if (-not ($row.FirstName -and $row.LastName -and $row.Department)) { $problem = 'missing fields' }
        elseif ($user) { $problem = 'already exists' }
    }
    elseif (-not $user) { $problem = 'not found' }
    elseif ($user.Enabled -ne 'True') { $problem = 'account is disabled' }
    elseif ($Action -eq 'Mover' -and -not ($row.NewDepartment -and $row.NewJobTitle)) { $problem = 'missing fields' }
    elseif ($Action -eq 'Mover' -and $user.Department -eq $row.NewDepartment -and $user.JobTitle -eq $row.NewJobTitle) { $problem = 'no change needed' }

    if ($problem) { Write-Warning "$upn skipped: $problem"; $skipped++; continue }
    if (-not $PSCmdlet.ShouldProcess($upn, $Action)) { continue }

    switch ($Action) {
        'Joiner' {
            $users += [pscustomobject]@{
                UserPrincipalName = $upn; DisplayName = "$($row.FirstName) $($row.LastName)"
                Department = $row.Department; JobTitle = $row.JobTitle
                Group = "grp-$($row.Department.ToLower())"; Licence = 'BusinessPremium'; Enabled = 'True'
            }
            $detail = "Created in grp-$($row.Department.ToLower())"
        }
        'Mover' {
            $new = "grp-$($row.NewDepartment.ToLower())"
            $detail = "$($user.Group) -> $new"
            $user.Department = $row.NewDepartment; $user.JobTitle = $row.NewJobTitle; $user.Group = $new
        }
        'Leaver' {
            $detail = "Disabled; removed $($user.Group) and $($user.Licence); hand over mailbox and OneDrive"
            $user.Enabled = 'False'; $user.Group = ''; $user.Licence = ''
        }
    }
    $users | Export-Csv $directory -NoTypeInformation
    [pscustomobject]@{ Time = Get-Date -Format s; Action = $Action; User = $upn; Detail = $detail } |
        Export-Csv $log -Append -NoTypeInformation
    Write-Host "$Action done: $upn ($detail)"
    $done++
}
Write-Host "Summary: $done processed, $skipped skipped"
