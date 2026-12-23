# ITSM Ticket Lifecycle

**Status:** Design with synthetic data. Not yet built in ServiceNow.

## Queues
| Group | Handles |
|---|---|
| L1 Service Desk | Sign-in, password, basic how-to and first response |
| L2 Collaboration | Permissions, sync, sharing and workflow faults |
| L2 Identity | Urgent MFA and account security issues |

## Routing rules (first match wins)
1. MFA reset at P1 or P2 -> L2 Identity
2. Permission request, sync fault, workflow error or external sharing -> L2 Collaboration
3. Any other P1 -> L2 Collaboration
4. Everything else -> L1 Service Desk

## Priority and resolution targets (assumed)
| Priority | Meaning | Target |
|---|---|---|
| P1 | Many users cannot work | 4 hours |
| P2 | A team is badly affected | 8 hours |
| P3 | One user affected | 24 hours |
| P4 | Request or minor issue | 72 hours |

## Problem management
1. Open a problem when 3 or more similar incidents occur within 7 days.
2. Link the incidents and name an owner.
3. Record impact, root cause and a workaround.
4. Escalate to the vendor with a case reference and set follow-up dates.
5. Apply the fix, confirm with affected users, then close the incidents and problem.

## Worked example: PRB0001 (simulated)
- **Symptom:** five SharePoint sync faults, 9-11 November 2026
- **Workaround:** use the files in the browser
- **Root cause:** library path names too long for the sync client (assumed scenario)
- **Vendor case:** DEMO-1042, opened 10 November, followed up 12 and 13 November
- **Fix:** shortened folder paths; users confirmed; closed 16 November

## Data
`tickets-sample.csv` holds 400 synthetic incidents, July to December 2026.
A blank `Resolved` value means the ticket is still open.
