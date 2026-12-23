# Project 2: Joiner-Mover-Leaver Automation

Automates the user lifecycle (onboard, change role, offboard) and finds licences that can be reclaimed.
**Phase A runs fully offline** against a CSV "mock directory". **Phase B** swaps the mock for Microsoft Graph.
All users, data and prices are fictional.

## Phase A: offline (complete when the self-test passes)

| Script | Purpose |
|---|---|
| `New-Joiner.ps1` | Create users, assign group and licence by department |
| `Move-User.ps1` | Change department and title, move group and licence |
| `Disable-Leaver.ps1` | Disable, remove group and licence, record handover |
| `New-SampleData.ps1` | Generate 30 fake users to demo the report |
| `Get-InactiveLicenseReport.ps1` | List reclaimable licences and calculate savings |
| `Test-Jml.ps1` | Run everything in a temporary folder and check the results |

Settings (domain, inactivity threshold, licence prices) are in `config.json`.

### Run it

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-Jml.ps1
powershell -ExecutionPolicy Bypass -File .\New-Joiner.ps1 -WhatIf
powershell -ExecutionPolicy Bypass -File .\New-Joiner.ps1
powershell -ExecutionPolicy Bypass -File .\Move-User.ps1
powershell -ExecutionPolicy Bypass -File .\Disable-Leaver.ps1
```

For the report demo, use a separate folder so your joiner data isn't overwritten:

```powershell
powershell -ExecutionPolicy Bypass -File .\New-SampleData.ps1 -OutputDir .\exports\sample
powershell -ExecutionPolicy Bypass -File .\Get-InactiveLicenseReport.ps1 -OutputDir .\exports\sample
```

Results go to `exports/` (ignored by Git).

### Safety features
- `-WhatIf` previews every change
- Safe to run twice; duplicates are skipped
- Rows with missing data, unknown users and invalid handovers are skipped with a warning
- Every change is written to `jml-log.csv`

## Phase B: Microsoft Graph (needs a tenant)

| Offline step | Graph replacement |
|---|---|
| Create user | `New-MgUser` |
| Assign licence | `Set-MgUserLicense` |
| Add or remove group | `New-MgGroupMember`, `Remove-MgGroupMemberByRef` |
| Change title or department | `Update-MgUser` |
| Disable account | `Update-MgUser -AccountEnabled:$false` |
| End sessions | `Revoke-MgUserSignInSession` |
| Last sign-in date | `Get-MgUser -Property signInActivity` (needs Entra ID P1) |

Plan: keep the same input files and logic, and replace each save with the matching call.

## Limitations
- Two people with the same name would get the same address; the second is skipped.
- Prices in `config.json` are examples.
- Sample data is generated, so dates and totals shift each day.
