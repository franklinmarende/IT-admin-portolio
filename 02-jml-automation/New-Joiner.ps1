# Offline test mode: "creates" users in a local CSV. No Microsoft account needed.
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$InputPath,
    [string]$Domain = 'example.com'
)
$ErrorActionPreference = 'Stop'
if (-not $InputPath) { $InputPath = Join-Path $PSScriptRoot 'joiners.csv' }
$outDir    = Join-Path $PSScriptRoot 'exports'
$directory = Join-Path $outDir 'mock-directory.csv'
$log       = Join-Path $outDir 'jml-log.csv'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory $outDir | Out-Null }

$existing = @()
if (Test-Path $directory) { $existing = @(Import-Csv $directory | ForEach-Object UserPrincipalName) }

foreach ($person in Import-Csv $InputPath) {
    if (-not ($person.FirstName -and $person.LastName -and $person.Department)) {
        Write-Warning "Skipped a row with missing fields: $($person.FirstName) $($person.LastName)"
        continue
    }
    $alias = "$($person.FirstName).$($person.LastName)".ToLower() -replace '[^a-z.]', ''
    $upn = "$alias@$Domain"
    if ($existing -contains $upn) {
        Write-Warning "Skipped, already exists: $upn"
        continue
    }
    if ($PSCmdlet.ShouldProcess($upn, "Create user and add to $($person.Department) group")) {
        [pscustomobject]@{
            UserPrincipalName = $upn
            DisplayName       = "$($person.FirstName) $($person.LastName)"
            Department        = $person.Department
            JobTitle          = $person.JobTitle
            Group             = "grp-$($person.Department.ToLower())"
            Enabled           = $true
        } | Export-Csv $directory -Append -NoTypeInformation
        [pscustomobject]@{ Time = Get-Date -Format s; Action = 'Joiner'; User = $upn } |
            Export-Csv $log -Append -NoTypeInformation
        $existing += $upn
        Write-Host "Created $upn"
    }
}
