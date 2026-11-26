# Change log – created & modified files

All files below are **newly created** in the separate project folder `ivf_care/`. **No file in any of the three audited repositories was modified, overwritten or deleted**; they were cloned read-only for research. No database reset / destructive command exists in the app.

## v1.0.0 – 26 Nov 2026

| File | Lines | Purpose |
|---|---|---|
| `.gitignore` | 9 | Build artefacts excluded |
| `README.md` | 151 | Setup, run, credentials, modules, limitations |
| `THIRD_PARTY_NOTICES.md` | 49 | AURA IVF MIT notice; licence status of audited repos |
| `analysis_options.yaml` | 4 | Analyzer config |
| `docs/AUDIT.md` | 41 | Repository research & base decision |
| `docs/CHANGELOG.md` | 13 | This file |
| `docs/TESTING.md` | 65 | Testing report & manual checklist |
| `lib/app_scope.dart` | 53 | SharedPreferences store adapter, AppState, AppScope |
| `lib/auth/auth_service.dart` | 67 | Username/password mock auth, remember-me, logout |
| `lib/auth/roles.dart` | 105 | 9 roles, demo accounts, permission matrix |
| `lib/data/entities.dart` | 546 | 25 module schemas (fields, statuses, relations) |
| `lib/data/repository.dart` | 406 | CRUD, validation, permissions, patient scoping, safe persistence, timeline |
| `lib/data/schema.dart` | 157 | Field/entity model, shared validators |
| `lib/data/seed.dart` | 473 | Deterministic fictional Maharashtra demo data |
| `lib/data/store.dart` | 19 | Storage interface + in-memory store |
| `lib/main.dart` | 64 | Entry point, safe init, login/shell switch |
| `lib/ui/charts.dart` | 402 | Animated bar/line/donut charts, stage stepper |
| `lib/ui/dashboards.dart` | 533 | Admin, 7 staff-role and patient dashboards |
| `lib/ui/entity_detail.dart` | 259 | Generic detail view, status change, linked records |
| `lib/ui/entity_form.dart` | 289 | Generic validated add/edit form |
| `lib/ui/entity_list.dart` | 383 | Generic list: search, filter, sort, actions |
| `lib/ui/extras.dart` | 987 | Couple timeline, cycle panel, follicle chart, embryo board & timeline, workflows, consent, appointment actions, cryo location, invoice & print preview, cycle comparison |
| `lib/ui/login_screen.dart` | 392 | Premium login with animated 3D emblem & demo credentials |
| `lib/ui/modules.dart` | 621 | Embryology lab, cryobank (map, simulated monitor), calendar, billing, stimulation screens |
| `lib/ui/nav.dart` | 60 | Module registry & role-filtered navigation |
| `lib/ui/print/print_stub.dart` | 3 | Print fallback (Android) |
| `lib/ui/print/print_web.dart` | 8 | Browser print (Web) |
| `lib/ui/print/printing.dart` | 1 | Conditional export |
| `lib/ui/shell.dart` | 267 | Responsive sidebar/drawer shell, top bar, logout |
| `lib/ui/theme.dart` | 134 | Palette, theme, icon map |
| `lib/ui/widgets.dart` | 463 | Glass cards, 3D tilt, stat cards, chips, banners, helpers |
| `pubspec.yaml` | 21 | Dependencies (shared_preferences only) |
| `setup.ps1` | 14 | Windows setup (flutter create web+android, pub get) |
| `setup.sh` | 13 | macOS/Linux setup |
| `test/app_smoke_test.dart` | 112 | All roles × modules UI smoke tests |
| `test/data_layer_test.dart` | 10 | Runs data self-test under flutter test |
| `tool/selftest.dart` | 162 | 686-check data-layer test |
