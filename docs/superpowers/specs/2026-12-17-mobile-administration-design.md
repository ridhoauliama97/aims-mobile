# Administrasi Mobile — Pengguna & Unit Organisasi

**Date:** 2026-12-17
**Status:** Approved via chat ("Ya silahkan buuat bro")

## Intent

Menambahkan irisan administrasi yang aman di mobile: pengguna dan unit
organisasi, memakai endpoint backend yang sudah ada dan mengikuti izin
pengguna. Tidak mengubah backend dan tidak menambah dependency.

## Scope

- Menu **Administrasi** di Profil → Layanan, tampil jika pengguna punya
  `users:read` atau `organization_units:read`.
- Hub `/admin` dengan tab **Pengguna** dan **Unit Organisasi** (tab hanya
  muncul untuk izin yang dimiliki).
- **Pengguna**
  - Daftar `GET /users` dengan pencarian `q`, filter status (Semua/Aktif/Nonaktif),
    menampilkan nama, username, status, ringkasan peran.
  - Detail `GET /users/:id`: profil, status, peran, karyawan tertaut, login
    terakhir, waktu dibuat/diubah.
  - Tambah `POST /users` (butuh `users:create`): username, display_name, email
    opsional, password (8–128), status. Tautan karyawan (`employee_id`) tidak
    diisi dari mobile.
  - Ubah `PATCH /users/:id` (butuh `users:update`): display_name, email, status.
  - Reset password `POST /users/:id/password` (butuh `users:update`): dialog
    password baru, validasi minimal 8 karakter; peringatan sesi dicabut.
- **Unit Organisasi**
  - Daftar `GET /organization-units` dengan pencarian `q` (`page_size` 500),
    menampilkan nama, kode, tipe, status aktif.
  - Detail `GET /organization-units/:id`: kode, tipe, induk (jika ada di daftar),
    kedalaman, status, waktu dibuat/diubah.
  - Tambah `POST /organization-units` (butuh `organization_units:create`):
    tipe unit, induk sesuai aturan level backend (`company` tanpa induk,
    `plant`←`company`, `division`←`plant`, `department`←`division`,
    `section`←`department`, `area`←`plant|department|section`), kode, nama,
    status aktif.
  - Ubah `PATCH /organization-units/:id` (butuh `organization_units:update`):
    nama, status aktif. Tidak ada hapus (backend tidak menyediakan DELETE).
- Semua operasi online-only, error `AppFailure` ditampilkan sebagai pesan;
  daftar/form memakai ulang `AsyncView`, `ScrollablePage`, `StickyActionBar`,
  `DashboardSection`, `StatusBadge`/format yang sudah ada.

## Non-goals

- Edit peran/permission/access scope/user-role (butuh endpoint terpisah dan
  izin tulis yang tidak dimiliki akun demo).
- Edit tautan karyawan (`employee_id`) atau modul master data lain.
- Administrasi workflow, konfigurasi, template notifikasi, outbox.
- Perubahan backend atau Report Center.

## Approaches

- **A. Parity penuh web**: semua resource administrasi (peran, izin, scope,
  workflow, konfigurasi). Ditolak: terlalu besar, banyak izin/resource tidak
  relevan untuk field-capture dan tidak bisa diuji dengan akun demo.
- **B. Pengguna + unit organisasi sesuai izin** (dipilih): dua area paling
  operasional, API sudah lengkap (kecuali delete), gating izin jelas, bisa
  diuji baca dengan akun demo dan tulis lewat widget test.
- **C. Read-only mirror**: hanya daftar/detail. Ditolak: backend sudah punya
  endpoint create/update yang berguna dan diminta "edit sesuai izin".

## Permission matrix

| Aksi | Permission |
|---|---|
| Lihat menu Administrasi | `users:read` atau `organization_units:read` |
| Daftar/detail pengguna | `users:read` |
| Tambah pengguna | `users:create` |
| Ubah pengguna / reset password | `users:update` |
| Daftar/detail unit | `organization_units:read` |
| Tambah unit | `organization_units:create` |
| Ubah unit | `organization_units:update` |

Backend tetap menjadi penegak izin; UI hanya menyembunyikan aksi yang tidak
diizinkan.

## Files (perkiraan)

- `lib/data/models/admin.dart`
- `lib/data/api/admin_api.dart`
- `lib/data/repositories/admin_repository.dart`
- `lib/features/admin/admin_screen.dart`
- `lib/features/admin/admin_user_detail_screen.dart`
- `lib/features/admin/admin_user_form_screen.dart`
- `lib/features/admin/admin_org_unit_detail_screen.dart`
- `lib/features/admin/admin_org_unit_form_screen.dart`
- Update `lib/app/data_providers.dart`, `lib/app/router.dart`,
  `lib/features/profile/profile_screen.dart`, checklist/slice log.
- Tests model/API/repository + widget tests (izin, daftar, detail, form
  validasi/simpan, reset password, filter pencarian).

## Catatan verifikasi

Akun demo hanya punya izin baca (`users:read`, `organization_units:read`);
tombol tambah/ubah/reset password tidak muncul di live. Jalur tulis diuji
dengan fake repository/API di widget test. Build debug dipasang dan alur
baca (daftar, cari, detail) diuji live di perangkat.
