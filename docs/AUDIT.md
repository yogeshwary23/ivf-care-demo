# Repository research & audit (performed before coding)

Date: 26 Nov 2026 · Repositories cloned read-only into a separate research folder; **none were modified**.

| Criterion | AURA IVF (attrixtech/fertility) | Medinin (ninjapayofficial/medinin) | Mediq (Liza-IITP/mediq-flutter-application) |
|---|---|---|---|
| Last commit | 19 Nov 2026 | 23 Sep 2023 | 7 Apr 2026 |
| Stack | Laravel 11 / PHP 8.2, Blade, Vite | Flutter, Dart `>=2.19.2 <3.0.0` | Flutter, Dart `^3.11.0` |
| License | **MIT** (WebOtApp Academy) | **None** (all rights reserved) | **None** (all rights reserved) |
| Structure | 16 Eloquent models, one 1,078-line `IvfController`, 4 Blade views | 20 flat files in `lib/` incl. `mainnn.dart`, `*Old.dart`, `*InWork.dart` duplicates | `providers/`, `models/`, `screens/`, `routing/` – clean layering |
| Authentication | Laravel session, email + password, 1-click role logins | Local doctor sign-up page | **Supabase cloud** email/password + sign-up |
| Roles | Clinical RBAC table (admin, doctors, embryology…) | Single doctor user | 4 roles (patient, clinic admin, doctor, pharmacy) |
| Persistence | MySQL/SQLite via migrations | `sqflite` (**no Flutter Web support**) | Supabase Postgres (**cloud service required**) |
| Dashboard | KPI counters, clinical benchmarks, action queues | Patient list only | Role dashboards (generic clinic) |
| Patient mgmt | Couples with wife/husband files, MRN, workup | Single-patient CRUD | Patient queue / records |
| IVF domain | **Complete**: leads → workup → stimulation/folliculometry → OPU/lab → ET/beta → failure RCA → ANC → delivery → cryobank | None | None |
| Web compatible | n/a (PHP web app) | No (sqflite, webview, open_file, flutter_pdfview) | Yes |
| Android compatible | n/a | Yes, but pinned to pre-Dart-3 SDK & 2022-era plugins | Yes |
| Code quality | Functional but monolithic controller | Low (dead/duplicate files, mixed concerns) | Good (`flutter analyze`: no issues per repo's `analyze.txt`) |

## Decision

1. **AURA IVF = clinical workflow reference** (as requested). It is PHP/Laravel, so per the brief it was **not converted** to Flutter; its module map and vocabulary informed the IVF CARE schema. MIT notice preserved in `THIRD_PARTY_NOTICES.md`.
2. **No Flutter repository was suitable as a base:**
   * Medinin cannot build on current Flutter (SDK upper bound `<3.0.0`), uses `sqflite` (breaks Flutter Web), and has no license.
   * Mediq is architecturally clean but depends on Supabase (cloud service + email login – both excluded by the brief: "no external authentication", "no cloud services", "username + password only") and has no license.
   * Copying code from unlicensed repositories would not respect the authors' copyright, which conflicts with "preserve original copyright and license notices".
3. Therefore – as the brief allows – a **separate Flutter demo application** was created (`ivf_care/`), re-implementing from scratch the reusable *ideas* seen in the audit (Mediq-style role enum + role-based routing and UI/service separation; AURA-style clinical modules). Nothing was blindly merged and all original projects remain untouched and recoverable.

## Architecture chosen

```
lib/
  data/      pure Dart: schema, 25 entity definitions, deterministic seed, repository (CRUD + validation + permissions + persistence)
  auth/      demo accounts, role → permission matrix, local username/password auth service
  app_scope  Flutter glue: SharedPreferences store adapter, ChangeNotifier bridge, InheritedNotifier
  ui/        theme, glass/3D widgets, charts (CustomPainter), login, shell, dashboards, generic list/detail/form, module screens
```
* **Persistence:** `shared_preferences` (localStorage on Web, SharedPreferences on Android) – one JSON document per table. Safe init seeds only missing tables; corrupt data is backed up, never wiped. No reset/destructive command exists.
* **Permissions** are enforced inside `Repository` (every list/get/save/delete) – the UI hiding buttons is a convenience, not the control. Patient accounts are scoped to their own couple.
* **Only one third-party package** (`shared_preferences`) to keep Web/Android builds predictable; charts and 3D effects are custom-painted for performance on ordinary Android phones.
