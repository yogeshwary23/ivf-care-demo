# Testing report

## Environment constraint (read first)
The authoring workspace could not download the Flutter SDK, pub.dev packages or the Android SDK (network allow-list). So:

* ✅ = actually executed / verified in the authoring environment
* ▶️ = written and statically verified, **must be run on your machine** with `flutter test` / `flutter run`

Nothing below is claimed as "working on device" unless marked ✅.

## 1. Static analysis ✅
`dart analyze lib test tool` (Dart SDK 3.14.1) against the real Flutter framework source code:

| Target framework | Errors | Warnings | Infos |
|---|---|---|---|
| Flutter 3.50 candidate (latest, Nov 2026) – lib + test + tool | 0 | 0 | 97 deprecation notices only (`withOpacity`, `DropdownButtonFormField.value`, `package:flutter/material.dart`) |
| Flutter 3.24.5 – lib | 0 | 0 | 0 |

App code is pinned to Dart language 3.4 so no newer-only syntax is used. `shared_preferences` was analysed through an API-identical stub (the real package could not be downloaded).

## 2. Data-layer test – `tool/selftest.dart` ✅ 686 / 686 passed
Executed with the plain Dart VM (the data layer has no Flutter dependency). Covers:

| Area | Checks |
|---|---|
| All 9 demo credentials log in with the right role; wrong password, email-style username and empty input rejected | ✅ |
| Seed counts: 30 couples, 60 patients, 8 doctors, 6 lab staff, 20 cycles, 15 OPU, 30 oocytes, 25 fertilization, 40 embryos, 12 transfers, 20 cryobank, 15 pregnancy, 40 appointments (16 today), 30 invoices, 24 enquiries | ✅ |
| Every seeded record passes the same validation as the forms, all references resolve | ✅ (≈600 checks) |
| Deterministic seed (two fresh databases byte-identical) | ✅ |
| Create couple → auto IDs CPL-0031 / PF-1031 / PM-1031; patients derived (62) | ✅ |
| Required-field, numeric range, OPU mature ≤ retrieved, invalid reference → rejected | ✅ |
| Status change keeps generated IDs; delete blocked while linked records exist; delete works otherwise | ✅ |
| Invoice total / Paid / Partially Paid / Pending computed; ₹18,50,000 Indian formatting | ✅ |
| Persistence: restart sees new + deleted records, **no re-seed**; corrupt table backed up, not destroyed | ✅ |
| Permissions: accountant ✗ embryos/delete couple; embryologist ✗ billing, ✓ grading; receptionist ✗ embryo edit | ✅ |
| Patient sees only CPL-0001 records, cannot open other couples, cannot edit | ✅ |
| Remember-me restores session; logout clears it; password never written to storage | ✅ |
| Couple medical timeline aggregates records across modules | ✅ |

## 3. Flutter tests ▶️ (`flutter test`)
* `test/data_layer_test.dart` – runs the 686 checks above under the Flutter test runner.
* `test/app_smoke_test.dart`
  * For **each of the 9 roles** at **1440×960 and 390×844**: log in, open **every module in that role's sidebar**, assert no exception / layout overflow, log out.
  * As admin at both sizes: open the **detail screen, edit form and new form of all 25 entities**.
  * Login form: empty-field validation, wrong password message, successful admin login reaches the dashboard.

## 4. Manual test checklist ▶️ (`flutter run -d chrome` and on an Android device)
| Feature | Steps |
|---|---|
| Login / roles | Tap each credential chip → Sign In → role dashboard; account menu → Log out |
| Remember me | Log in with it ticked → reload page / restart app → still logged in |
| Couple registration | Couples → Add Couple → submit empty (errors) → fill → saved with new IDs → open profile: timeline, history |
| IVF cycle | IVF Cycles → open active cycle → Advance stage → stepper moves; follicle chart & embryo board visible |
| Stimulation | Stimulation Monitoring → switch cycle in chart → add a visit → chart updates |
| OPU | Open scheduled OPU → workflow button advances status; edit with mature > retrieved → blocked |
| Andrology / ICSI / fertilization | Add records; ICSI links a semen sample |
| Embryo development & grading | Embryology Lab → choose cycle → tap embryo → Day 1-6 timeline; edit grade |
| Transfer / pregnancy | Add transfer → add beta hCG record referencing it |
| Cryobank | Storage map → tap canister; renewal alerts; simulated LN₂ alert on T3 → refill |
| Consents | Pending consent → Simulate upload → Signed + history |
| Appointments | Calendar → pick day → + book; open → reschedule / cancel |
| Billing | Open invoice → Record payment → status changes; Print preview → Print (Web) |
| Search / filter / sort | Any list: type in search, choose status filter, change sort & direction |
| Persistence | Add a record, reload / restart → record still there |
| Permissions | Log in as `accounts` → no lab modules in sidebar; as `patient` → only own data, no add/edit buttons |
