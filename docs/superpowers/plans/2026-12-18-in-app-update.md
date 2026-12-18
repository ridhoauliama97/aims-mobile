# In-App Update Implementation Plan

**Goal:** Allow installed devices to check, download, and install newer APK builds from inside the app.

**Architecture:** `UpdateService` fetches latest GitHub release, compares build number with `PackageInfo`, downloads APK to temp storage with progress, and opens Android installer via `open_filex`; `UpdateController` holds state; `UpdateSection` renders in Profile → Tentang; `MainActivity` method channel handles install permission.

**Spec:** `docs/superpowers/specs/2026-12-18-in-app-update.md`

## Tasks

- [x] `AppReleaseInfo` model parses tag `v<version>-build.<N>` + asset `aims-mobile.apk`.
- [x] `UpdateService`/`HttpUpdateService` + provider (GitHub API, download, size check, installer, permission channel).
- [x] `UpdateController`/state: idle/checking/upToDate/available/needsPermission/downloading/readyToInstall/error.
- [x] `UpdateSection` in Profile → Tentang with auto-check, manual check, progress bar, permission prompt, retry/install buttons.
- [x] Android manifest `REQUEST_INSTALL_PACKAGES` + MainActivity method channel `aims/update`.
- [x] Tests: model parse, controller states (available/upToDate/error/progress/permission/retry), widget states.
- [x] Full `flutter analyze`/`flutter test`; build +20 with updater; publish +21; live update +20 → +21 on `c320a869`.
- [x] Docs/checklist, commit & push, publish final release +21.
