# Joiner-Mover-Leaver Automation

**Status:** Offline simulation. Not yet tested against Microsoft Entra ID.

## Goal
Automate user onboarding, role changes and offboarding, and find licences that
can be reclaimed.

## Files
| File | Purpose |
|---|---|
| `Invoke-JML.ps1` | Joiner, mover and leaver actions on a CSV "directory" |
| `Get-InactiveReport.ps1` | Licensed accounts with no sign-in for 90 days |
| `joiners.csv`, `movers.csv`, `leavers.csv` | Fictional input data |
| `signins-sample.csv` | Simulated sign-in dates |

## Run
```powershell
.\Invoke-JML.ps1 -Action Joiner -WhatIf
.\Invoke-JML.ps1 -Action Joiner
.\Invoke-JML.ps1 -Action Mover
.\Invoke-JML.ps1 -Action Leaver
.\Get-InactiveReport.ps1 -AsOf 2026-12-23
```
Results are written to `exports/`, which Git ignores.

## Safeguards
- `-WhatIf` previews changes
- Duplicate, missing and disabled accounts are skipped with a warning
- Each completed action is logged

## Savings calculation
Licences to review x monthly price x 12. The price of USD 22 is an assumption
to be replaced with a sourced figure. A flagged account needs checking before
its licence is removed (for example, staff on extended leave).

## Next steps
Connect to Microsoft Graph, test on fictional users and record screenshots.
