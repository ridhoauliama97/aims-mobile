# Home Badge Refresh & Login Flow Implementation Plan

**Goal:** Refresh module badges on Beranda after processing work and add loading/success/splash/failure UX to login.

**Architecture:** Invalidate home providers at AppShell Beranda tab and after Audit detail return; split login authentication into verify + complete phases; render loading/splash states in LoginScreen and show success dialog before later session completion.

**Spec:** `docs/superpowers/specs/2026-12-18-home-badge-and-login-flow.md`

## Tasks

- [x] `AppShell` tab Beranda invalidates `homeDashboardProvider` and `homeWorkProvider`.
- [x] `AuditListScreen` refreshes list + home providers after returning from audit detail.
- [x] `SessionController.authenticateLogin` / `completeLogin`; keep `login()` wrapper.
- [x] `LoginController` stores pending profile; exposes complete/cancel.
- [x] `SplashView` extracted from `SplashScreen`.
- [x] `LoginScreen`: full-screen loading, success AlertDialog (`Login berhasil`, welcome name), splash 1s, then authenticate; failure returns to form with error.
- [x] Tests: `home_badge_refresh_test.dart`, updated `login_screen_test.dart`; full `flutter analyze`/`flutter test`.
- [x] Bump build, build release, install on `c320a869`, live smoke login/logout flow and Beranda.
- [x] Update checklist slice log; commit & push.
