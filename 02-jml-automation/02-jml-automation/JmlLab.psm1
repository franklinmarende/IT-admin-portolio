# Shared helpers for the offline joiner-mover-leaver lab.
$script:Root = $PSScriptRoot
$script:Schema = 'UserPrincipalName','DisplayName','Department','JobTitle','Group','License',
                 'Enabled','Created','LastSignIn','LeaverDate','PreviousGroup','PreviousLicense','HandoverTo'

function Get-JmlConfig {
    Get-Content (Join-Path $script:Root 'config.json') -Raw | ConvertFrom-Json
}

function Get-JmlPaths {
    param([string]$OutputDir)
    if (-not $OutputDir) { $OutputDir = Join-Path $script:Root 'exports' }
    if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir | Out-Null }
    [pscustomobject]@{
        OutputDir = $OutputDir
        Directory = Join-Path $OutputDir 'mock-directory.csv'
        Log       = Join-Path $OutputDir 'jml-log.csv'
        Report    = Join-Path $OutputDir 'inactive-licence-report.csv'
        Summary   = Join-Path $OutputDir 'licence-savings-summary.csv'
    }
}

function Get-JmlDefaultInput {
    param([string]$FileName)
    Join-Path (Join-Path $script:Root 'data') $FileName
}

function New-JmlUserRecord {
    param([hashtable]$Values)
    $record = [ordered]@{}
    foreach ($name in $script:Schema) { $record[$name] = '' }
    foreach ($key in $Values.Keys) { $record[$key] = $Values[$key] }
    [pscustomobject]$record
}

function Get-JmlDirectory {
    param([string]$Path)
    if (Test-Path $Path) { @(Import-Csv $Path) } else { @() }
}

function Save-JmlDirectory {
    param($Users, [string]$Path)
    @($Users) | Export-Csv $Path -NoTypeInformation -Encoding UTF8
}

function Write-JmlLog {
    param([string]$Path, [string]$Action, [string]$User, [string]$Detail = '')
    [pscustomobject]@{
        Time   = Get-Date -Format 's'
        Action = $Action
        User   = $User
        Detail = $Detail
    } | Export-Csv $Path -Append -NoTypeInformation -Encoding UTF8
}

function Get-JmlLicenceFor {
    param($Config, [string]$Department)
    $match = $Config.departmentLicences.PSObject.Properties[$Department]
    if ($match) { $match.Value } else { $Config.defaultLicence }
}

function ConvertTo-JmlAlias {
    param([string]$First, [string]$Last)
    ("$First.$Last".ToLower()) -replace '[^a-z.]', ''
}

Export-ModuleMember -Function *-Jml*
