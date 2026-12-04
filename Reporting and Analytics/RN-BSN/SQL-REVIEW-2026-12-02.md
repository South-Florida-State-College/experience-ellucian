# RN-BSN SQL review and live source checks

All nine supplied SQL files were read in full. The originals were not changed. Three SELECT-only aggregate checks were run in Reporting & Analytics against data-warehouse on December 2, 2026. No student IDs, names, individual grades, or demographic records were displayed or exported by those checks. The original nine reports were not each executed unchanged.

## File-by-file review

| File | Useful data | Integration limitations |
| --- | --- | --- |
| Student Master Revised.sql | First observed program term, first nursing attempt, selected-term registration evidence, status, enrollment status date, formal award date | Historical cohort since 202010; latest_program ranks only 7610 records and therefore cannot establish that a student has not subsequently left the program. First nursing term includes any listed attempt. Term and age-date defaults are fixed. Independent MAX demographic fields do not select one authoritative source row. |
| Nursing Progression Revised.sql | Twelve nursing course columns with all listed attempt histories, grades, and source flags | Historical cohort; no course-origin distinction, no explicit grade-release validation, and first-priority flags are source evidence rather than audit applicability. Repeated warehouse rows may repeat attempt text. Does not calculate 11/12 fulfillment. |
| Degree Requirements Revised.sql | Gen Ed courses, Humanities, language pairs, chemistry, historical microcomputer evidence, civic courses, FCLE indicator, language/civic attributes, nursing audit date | Course/attribute presence is not fulfillment. Transfer grades appear in its evidence text and must be stripped before reuse. FCLE score-1 interpretation is stated in a comment, not independently established by this SQL. Current-vs-historical attribute applicability and audit currency remain unresolved. |
| Outcomes & Reporting Revised.sql | First observed program/nursing term, formal BS award evidence/date/year | Historical cohort. Awards are intentionally all available history rather than as-of the selected term. Does not supply retention, employment, or on-time completion. |
| RN-to-BSN Tracker — Graduates.sql | Formal BS awards, first nursing term, age at award, current demographics, optional award-year filter | Distinct graduates among the historical cohort. Demographics are not award-date snapshots. Optional award-year filter is applied before ranking, so the selected-year first award may differ from the all-history first award. No reporting cutoff for program or course history. |
| RN-to-BSN Tracker — Dashboard Metrics.sql | Historical tracked population, nursing registrations, formal awards, selected award-year count | Labels correctly distinguish historical/current and registration/census evidence. Fixed term/year defaults must be replaced for automatic current-term operation. The 70% ELA is a baseline constant, not a measured outcome. |
| RN-to-BSN Tracker — Report Workspace.sql | Aggregate FCN/ACEN workspace with demographic distributions and explicit unverified metrics | Depends on saved questions 464 and 463; these must be inspected/expanded before using outside Reporting & Analytics. Hardcoded September 30, 2025 census and AY 2025–2026 scope. The file alone does not contain those dependency definitions. |
| RN-BSN Student Lookup.sql | Filtered program, nursing attempt, and formal award histories | Requires at least one filter. It is a lookup tool, not an always-current roster. Course/award history has no reporting cutoff. CRNs alone are not globally unique across terms; course/term/origin/sequence are needed to reconcile attempts. |
| RN-BSN cohort and formal award check.sql | First-nursing cohort and formal awards by selected cutoff | Cohort definition uses all listed-course rows without qualifying registration or admission checks. Earliest graduation term and earliest award date are aggregated independently and can describe different records. It cannot establish an official on-time-completion rate without an approved cohort definition. |

Seven of the nine original outputs include a Student ID column. Those outputs must not be copied into the Experience payload. Report Workspace and Dashboard Metrics are aggregate-only outputs. Stored-question references and Metabase template syntax are not directly portable to Data Connect SQL.

## Live comparison 1: population and registrations

The current term was resolved from STVTERM dates, with a single matching 10/20/30 term required. Current active roster logic matched the PROD pipeline: latest effective SGBSTDN record, status AS, program 7610 in program 1 or 2.

| Metric | Result |
| --- | ---: |
| Current term | 202710 |
| Supplied historical cohort from 202010 through current term | 339 |
| Current active roster | 278 |
| Intersection of historical cohort and current active roster | 244 |
| Listed NUR registration flags in historical cohort, current term | 73 |
| Those registered students also in active roster | 73 |
| Formal BS awards in historical cohort, all available history | 100 |
| Those awarded students also in active roster | 34 |

Thus 34 current active students are outside the supplied historical cohort, while 95 historical cohort students are outside the current active roster. Preserve the PROD roster definition and LEFT JOIN additional evidence rather than replacing it with the historical cohort.

## Live comparison 2: course evidence

The complete course pools from the supplied nursing and degree-requirement SQL were tested against the 278 active students. The result contained 41 course rows. Institutional pass evidence required institution_course_ind=Y, course_passed_ind=Y, no transfer origin, no withdrawal/waitlist, and no in-progress flag on that row. These counts are distinct students per course and must not be added together to count unique students.

| Course | Institutional pass evidence | Transfer pass evidence | In-progress evidence |
| --- | ---: | ---: | ---: |
| CHM 1020 | 107 | 11 | 9 |
| ENC 1101 | 185 | 91 | 5 |
| ENC 1102 | 148 | 70 | 6 |
| STA 2023 | 146 | 42 | 16 |
| SPC 2608 | 148 | 36 | 8 |
| MAC 1105 | 195 | 51 | 8 |
| AMH 1020 | 26 | 19 | 0 |
| POS 1041 | 138 | 17 | 9 |
| HUM 2020 | 114 | 27 | 2 |
| ASL 2140C | 7 | 2 | 0 |
| ASL 2150C | 7 | 1 | 0 |
| SPN 1120C | 15 | 8 | 2 |
| SPN 1121C | 12 | 10 | 0 |

No rows in the tested pools simultaneously had course_passed_ind=Y and in_progress_course_ind=Y. This does not establish consistency of every other source flag or current applicability. Transfer pass evidence also exists for NUR 3125 and NUR 4636C; the institutional-only tracker intentionally does not certify those transfers.

## Live comparison 3: status and awards

| Metric | Result |
| --- | ---: |
| Active students with listed NUR in-progress source flags before current term | 15 |
| Active students with listed NUR in-progress source flags in current term | 65 |
| Active students with any formal program 7610 BS award | 43 |
| Historical-cohort students with formal BS award in Banner AY 2026 | 21 |

The 43 award count agrees with the PROD summary. Prior-term in-progress evidence must not automatically become current-term enrollment; source flags and registration/transcript reconciliation serve different purposes. A recorded pass is not necessarily the required minimum grade, sufficient credits, or an applicable audited course.

## What can be reused next

Retain the existing active roster and append dated source evidence for Humanities, language courses/attributes, institutional recorded-pass and in-progress flags, first observed program term, and formal award date/year. Keep transfer grades and IDs out of the response. Use separate labels for source evidence and audit completion.

These files do not resolve the approved Fall 2026 11-versus-12 rule, transfer applicability, current Gen Ed/Civic Literacy fulfillment, or warehouse refresh timestamp. Previously verified nursing audit dates and FCLE evidence remain the appropriate noncertifying display until those rules and current audits are reconciled.

No PROD pipeline, dashboard, or Experience extension was changed during this review. The final aggregate validation result is left open as an unsaved Reporting & Analytics question.
