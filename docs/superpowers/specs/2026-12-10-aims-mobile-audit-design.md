# AIMS Mobile — Audit Internal v1

- Status: menunggu persetujuan
- Tanggal: 2026-12-10
- Repo: `git@github.com:ridhoauliama97/aims-mobile.git`
- Backend: `Z:\aims\aims` (NestJS + Fastify + Prisma)

## 1. Intent

Aplikasi Android untuk petugas lapangan AIMS menjalankan **Audit Internal** dari HP: melihat audit yang ditugaskan, memulai audit, mengisi checklist, mengambil foto bukti, mengangkat temuan, dan submit. Modul berikutnya: 5S, P3, lalu CAPA.

Alasan: eksekusi audit sekarang dilakukan lewat web desktop dan kertas. Petugas harus bolak-balik mencatat, foto bukti terpisah dari jawaban, dan progres tidak terlihat sampai audit selesai. Aplikasi ini membuat jawaban + bukti + temuan terekam di tempat kejadian, dengan toleransi WiFi perusahaan yang kadang down.

## 2. Pengguna dan konteks

- **Auditor** (role `AUDITOR`) dan **Audit Manager** yang ikut turun ke lapangan.
- Jam kerja Senin–Sabtu, 08:00–18:00. Device Android, kemungkinan besar HP perusahaan.
- Terhubung WiFi perusahaan. Sinyal biasanya ada, tetapi sering down beberapa menit sampai jam.
- Login memakai NIK + password. Password tidak pernah disimpan di device.
- Satu audit berisi puluhan item checklist, biasanya diselesaikan dalam satu sesi, kadang tersela antar area.

## 3. Goals

1. Login dan hanya melihat audit tempat user menjadi lead auditor atau anggota tim.
2. Melihat detail audit: jadwal, tim, scope, unit auditee, status.
3. Memulai audit dengan memilih checklist published, lalu mengisi item.
4. Menjawab item (`comply` / `non_comply` / `not_applicable`) dengan catatan.
5. Menambahkan foto bukti dari kamera atau galeri pada item yang sudah dijawab.
6. Mengangkat temuan dari item `non_comply`.
7. Submit hasil audit, dengan pengaman jawaban dan antrean.
8. Tetap bisa mengisi checklist saat WiFi putus; jawaban/foto tersimpan lokal dan tersinkron otomatis saat koneksi kembali, tanpa duplikasi.
9. Tampilan lapangan: besar, kontras tinggi, satu tangan, Bahasa Indonesia.

## 4. Non-goals (v1)

- Membuat/mengubah audit plan, checklist template, atau master data.
- Verifikasi, penolakan, dan penutupan audit (tetap di web).
- Modul 5S, P3, CAPA (fase berikutnya, satu per satu).
- iOS, tablet, landscape.
- Push notification. Status sinkron hanya terlihat di dalam app.
- Offline browsing penuh. Cache hanya untuk audit yang pernah dibuka.
- Mode gelap.
- Fitur akun: ganti password, avatar, tanda tangan (tetap di web).

## 5. Anti-goals

- **Kehilangan data senyap.** Jawaban atau foto tidak boleh hilang karena app ditutup, request gagal, atau sesi habis.
- **Duplikasi.** Retry tidak boleh membuat temuan atau lampiran ganda.
- **Table desktop di HP.** Tidak ada tabel padat, teks kecil, atau tombol < 48dp.
- **Password tersimpan.** Tidak ada "remember password".
- **Endpoint khusus mobile.** Backend tetap dipakai apa adanya; hanya satu filter kecil yang ditambahkan.

## 6. Constraints

- Auth hanya cookie `aims_session` (HttpOnly, SameSite=Lax, TTL default 480 menit). Tidak ada Bearer token, tidak ada refresh token.
- Semua endpoint di `/api/v1`. Error berbentuk `{ code, message, correlationId, details? }`.
- Upload lampiran: raw binary body + `Content-Type` + header `x-file-name` + query `evidence_role`; wajib header `Idempotency-Key`. Batas body 50 MB.
- Jawaban item: `PUT /audit-execution-items/:id/response` (upsert, unik per item).
- Temuan hanya bisa diangkat dari response `non_comply`, dan satu response maksimal satu temuan.
- Bukti hanya bisa diunggah setelah response ada.
- Konfigurasi `audit.non_comply_finding_mode` bisa `automatic`: response `non_comply` langsung membuat temuan. App harus membaca ulang item setelah menyimpan response dan menyesuaikan tombol "Buat temuan".
- `audit.require_all_items_answered` adalah konfigurasi per unit yang tidak dapat dibaca app. App **tidak** memblokir submit karena item kosong; app menampilkan ringkasan dan membiarkan server memutuskan.
- Response yang sudah punya temuan tidak boleh berubah dari `non_comply` ke nilai lain.
- `POST /audit-plans/:id/transitions/start` mengembalikan **plan**, bukan execution. App harus mengambil ulang detail plan untuk mendapat `execution.id`.
- Cookie disimpan di secure storage. Base URL API lewat `--dart-define=API_BASE_URL`; default emulator `http://10.0.2.2:4000`.
- Android only. Portrait only. Flutter 3.50 / Dart 3.14 (stable saat ini).

## 7. Pendekatan yang dipertimbangkan

| | Pendekatan | Kelebihan | Kekurangan | Keputusan |
|---|---|---|---|---|
| **A** | Native Flutter, cache JSON + antrean operasi berbasis file, foto di direktori app | Cepat jadi, cukup untuk WiFi yang kadang putus, mudah diperluas per modul | Bukan database offline penuh; audit yang belum pernah dibuka tidak tersedia offline | **Dipilih** |
| **B** | Offline-first SQLite (Drift), mirror skema server + sync engine | Tahan tanpa sinyal, cocok untuk patroli di blank spot | Pekerjaan jauh lebih besar, duplikasi skema, logika konflik | Ditunda sampai ada kebutuhan blank spot |
| **C** | WebView membungkus web yang ada | Termurah | UI desktop padat, kamera/offline buruk, tidak menjawab kebutuhan lapangan | Ditolak |

Alasan A: kebutuhan offline yang nyata adalah "jangan sampai kehilangan jawaban/foto saat WiFi putus", bukan "bekerja berjam-jam tanpa jaringan". Antrean lokal memenuhi itu dengan biaya jauh lebih kecil.

## 8. Arsitektur

### 8.1 Stack

- Flutter + Material 3, Dart 3.14.
- **Riverpod** untuk state, **go_router** untuk navigasi, **Dio** untuk HTTP.
- `flutter_secure_storage` untuk cookie sesi.
- `connectivity_plus` untuk memicu sinkron saat koneksi kembali.
- `image_picker` (kamera/galeri) + `flutter_image_compress`.
- `path_provider` untuk cache, antrean, dan media.
- `uuid` untuk `Idempotency-Key`; `intl` untuk format tanggal `id_ID`.
- Tanpa code generation pada v1: model ditulis tangan (immutable class + `fromJson`). Alasan: jumlah model kecil dan payload stabil. Jika model bertambah banyak, pertimbangkan `freezed`/`json_serializable`.

### 8.2 Lapisan

```
lib/
  app/          bootstrap, router, theme, providers global
  core/         config, http client, cookies, errors, result, formatters
  data/         model + api + repository per domain
  features/     auth, audits, sync, profile (UI + controller)
  shared/       widget umum (status badge, empty/error state, foto)
```

Aturan: UI tidak memanggil Dio langsung; hanya repository. Repository memakai cache + outbox, bukan hanya HTTP.

### 8.3 Sesi dan auth

- `POST /auth/login` → 204 + `Set-Cookie`. Interceptor menangkap `aims_session` dan menyimpannya di secure storage.
- Setiap request menambahkan header `Cookie: aims_session=<value>`.
- `GET /auth/me` setelah login untuk profil + permission. Profil di-cache di memori; tidak persist.
- 401 di mana pun: hapus cookie, hentikan flush outbox, arahkan ke login dengan pesan "Sesi berakhir. Silakan masuk lagi." Data lokal tetap.
- Logout: panggil `POST /auth/logout`, hapus cookie, cache, dan outbox. Jika ada operasi tertunda, tampilkan konfirmasi bahwa data yang belum tersinkron akan hilang.
- Tidak ada refresh token. App tidak menyimpan kredensial.

### 8.4 API client

- Base URL dari `--dart-define=API_BASE_URL`; build release gagal cepat jika kosong.
- Timeout: connect 10 dtk, receive 20 dtk, upload 60 dtk.
- Error dipetakan ke objek `AppFailure` dengan pesan Indonesia; `correlationId` ditampilkan di detail error yang bisa disalin.
- Rate limit login (429) ditampilkan sebagai pesan "Terlalu banyak percobaan. Coba lagi beberapa menit."
- Tidak ada retry generik di client. Retry hanya lewat outbox.

### 8.5 Cache lokal

- Lokasi: application support directory. Penulisan atomik (tulis file sementara lalu rename).
- `cache/audit-list-<filter>.json` — hasil sukses terakhir per tab.
- `cache/audit-<planId>.json` dan `cache/execution-<executionId>.json` — detail plan + execution (item, response, jumlah bukti, temuan).
- `media/<uuid>.jpg` — foto yang belum terunggah; dihapus setelah upload sukses.
- Buka detail: tampilkan cache dulu, lalu refresh di latar belakang jika online. Jika offline dan cache tidak ada, tampilkan penjelasan + tombol coba lagi.
- Setelah setiap mutasi lokal/sukses, cache execution diperbarui agar UI tetap konsisten.

### 8.6 Outbox dan sinkronisasi

Operasi yang diantrekan:

| Operasi | Endpoint | Kunci unik | Catatan |
|---|---|---|---|
| `respond` | `PUT /audit-execution-items/:id/response` | item id | Satu operasi per item; edit berikutnya **mengganti payload di posisi antrean yang sama** |
| `finding` | `POST /audit-execution-items/:id/finding` | item id | Hanya setelah respond `non_comply` sukses |
| `evidence` | `POST /audit-execution-items/:id/evidence` | uuid operasi | Raw binary + `Idempotency-Key` disimpan bersama operasi |

Aturan:

- Transisi (`start`, `submit`) **online-only**, tidak masuk antrean. Submit hanya aktif jika antrean kosong.
- Flush FIFO. Karena finding/bukti bergantung pada response, posisi antrean tidak boleh berubah saat payload respond diganti.
- Pemicu flush: app dibuka, koneksi kembali, pull-to-refresh, dan tombol "Sinkron sekarang".
- Sukses → hapus operasi, perbarui cache, hapus file media jika operasi evidence.
- Gagal jaringan/timeout/5xx → hentikan flush, simpan operasi, tampilkan status "Menunggu koneksi". Coba lagi nanti.
- Gagal 400/409/422 → tandai `failed`, tampilkan di layar Sinkronisasi dengan aksi **Coba lagi** atau **Buang** (konfirmasi). Tidak pernah dibuang otomatis.
- 401 → hentikan flush dan minta login ulang.
- **Ambigu (request terkirim, respons hilang)**:
  - `respond` aman diulang karena PUT idempotent.
  - `evidence` aman karena `Idempotency-Key`.
  - `finding` tidak punya idempotency di backend. Sebelum retry, refresh item; jika `finding` sudah ada, anggap sukses.
- Badge "Menunggu sinkron" per item dan banner global berisi jumlah operasi tertunda.
- File antrean ditulis sebelum request dikirim; app boleh mati kapan saja tanpa kehilangan operasi.

### 8.7 Media

- Sumber: kamera dan galeri.
- Kompres sebelum masuk antrean: sisi terpanjang maks 1600 px, JPEG kualitas 80, target < 2 MB.
- Nama file: `audit-<itemId>-<timestamp>.jpg`.
- Thumbnail di item; ketuk untuk pratinjau; hapus hanya untuk foto yang belum terunggah.
- Setelah sukses upload, file lokal dihapus dan item menampilkan bukti dari server (jumlah + daftar).

### 8.8 State dan navigasi

- Provider utama: `sessionProvider`, `brandingProvider`, `auditListProvider(filter)`, `auditDetailProvider(planId)`, `executionProvider(executionId)`, `outboxProvider`, `syncControllerProvider`.
- Router: splash → login ↔ audit list → detail → checklist → item. Redirect berbasis status sesi.
- Semua teks UI Bahasa Indonesia. Format tanggal `id_ID` (contoh: "10 Des 2026").

## 9. Perubahan backend

Satu perubahan kecil di `apps/api`:

- `listAuditPlansSchema`: tambah `mine` (enum `'true'|'false'` → boolean, opsional).
- `AuditPlanService.list`: jika `mine`, tambahkan `OR: [{ lead_auditor_user_id: principal.userId }, { audit_auditors: { some: { user_id: principal.userId } } }]` ke `AND`.
- Test: plan milik auditor lain tidak muncul saat `mine=true`; lead auditor dan anggota tim muncul; tanpa `mine` perilaku lama tidak berubah.
- Tanpa migration. Butuh deploy ulang API sebelum app dipakai.

## 10. Layar dan alur

### 10.1 Splash

Logo + nama app dari `/branding` (fallback "AIMS"). Cek cookie → `/auth/me`. Ada sesi → Audit Saya; tidak ada → Login.

### 10.2 Login

Logo, NIK, password, tombol "Masuk". State: loading, salah kredensial, throttle 429, server tidak terjangkau. Tidak ada tautan "lupa password" (reset oleh admin).

### 10.3 Audit Saya

- Tab/filter: **Akan datang** (`planned`, `scheduled`, `rescheduled`), **Berjalan** (`in_progress`), **Selesai** (`submitted`, `verification`, `completed`, `closed`), **Semua**.
- Kartu/baris: `plan_no` (mono), judul, badge status, rentang jadwal, unit, peran (Lead/Anggota), badge sinkron jika ada operasi tertunda untuk audit itu.
- Pull-to-refresh; empty state "Belum ada audit untuk Anda"; error state dengan coba lagi.
- Sumber: `GET /audit-plans?mine=true&status=...&page=1&page_size=50`.

### 10.4 Detail Audit

Header: judul + status. Isi: jadwal, objective, scope, tim auditor, unit auditee, temuan yang sudah ada. Aksi utama:

- status `planned`/`scheduled`/`rescheduled` → **Mulai Audit**.
- sudah ada execution → **Buka Checklist** (progress jawaban).
- `submitted`/`completed` → baca saja.

### 10.5 Mulai Audit

Bottom sheet: pilih checklist published (`GET /audit-checklist-templates?is_active=true`, nilai `current_version_id`; otomatis terpilih jika hanya satu), unit auditee opsional, catatan opsional. Submit → `POST /audit-plans/:id/transitions/start`, lalu refetch detail, lalu buka checklist. Online-only.

### 10.6 Checklist

- Header progress: `12/38 terjawab`, progress bar, indikator sinkron.
- Daftar per `section_title`; tiap baris: rail warna status (hijau/merah/abu/putus-putus untuk tertunda), `item_no`, pertanyaan (maks 2 baris), jumlah foto, chip temuan.
- Tap item → layar item. Filter "Belum dijawab" opsional di v1.

### 10.7 Item

- Pertanyaan penuh + guidance.
- Tiga tombol besar: **Sesuai**, **Tidak sesuai**, **N/A**. Memilih langsung menyimpan lokal + antre.
- Catatan (textarea).
- Foto: kamera / galeri; tombol nonaktif sampai ada jawaban (backend mensyaratkan response).
- **Buat Temuan** hanya untuk `non_comply` dan jika belum ada temuan. Jika mode otomatis membuat temuan, tombol berubah menjadi tautan "Lihat temuan" setelah refresh.
- Response yang sudah punya temuan dikunci pada `non_comply`.
- Status simpan: "Tersimpan" / "Menunggu sinkron" / "Gagal — coba lagi".

### 10.8 Form Temuan

Field: judul (opsional, otomatis jika kosong), deskripsi, jenis temuan, klasifikasi. Field detail (condition, criteria, cause, impact, recommendation, due date) tersedia di bagian "Detail tambahan" yang bisa dibuka; semuanya opsional di backend. Setelah sukses, item menampilkan nomor temuan.

### 10.9 Submit

Ringkasan: `x/y` terjawab, `n` foto, `m` temuan. Jika antrean belum kosong → tombol nonaktif + "Sinkronkan dulu". Jika ada item kosong → konfirmasi (server yang memutuskan). Submit → `POST /audit-plans/:id/transitions/submit`, lalu kembali ke detail dengan status baru.

### 10.10 Profil

Nama, NIK, role, avatar (dari `/auth/me/avatar`), versi app, status antrean, tombol **Sinkron sekarang**, **Keluar**.

## 11. Arah visual

Memakai prinsip `frontend-design`, `ui-taste`, `ui-ux-pro-max`, dan `ui-design`. Konsep: **"Rails and signals"** — alat audit lapangan yang statusnya terbaca sekilas di area produksi.

- **Karakter**: tenang, padat informasi, tanpa dekorasi. Satu elemen yang berani: rail status vertikal di tiap item checklist. Sisanya disiplin.
- **Warna**: Ink `#0F172A`, Slate `#334155`, Muted `#64748B`, Paper `#F8FAFC`, Surface `#FFFFFF`, Border `#E2E8F0`. Brand navy `#1E3A5F` (header/identitas, selaras web), aksi biru `#2563EB` (selaras web). Sinyal: sesuai `#16A34A`, tidak sesuai `#DC2626`, N/A `#64748B`, tertunda `#D97706`. Tidak memakai warna sinyal untuk dekorasi.
- **Tipografi**: Plus Jakarta Sans (UI, judul, isi) + JetBrains Mono (kode audit, nomor item, timestamp). Body 16sp, line-height 1.5; skala 28/20/16/14/12. Font dibundel agar tetap tampil offline.
- **Layout**: gutter 16dp, grid 8dp, radius 12dp hanya untuk kartu dan sheet — bukan semua elemen. Baris checklist memakai divider, bukan kartu bertumpuk. Aksi utama berupa bottom bar full-width 52dp dengan safe area.
- **Ikon**: satu keluarga (Material Symbols outlined). Tanpa emoji sebagai ikon.
- **Motion**: 150–220 ms ease-out untuk pemilihan jawaban, badge sinkron, dan transisi sheet. Tidak ada animasi masuk per section. Hormati `MediaQuery.disableAnimations`.
- **Aksesibilitas**: target sentuh ≥ 48dp, kontras ≥ 4.5:1, label TalkBack, dukungan font scale sampai 1.3, status tidak hanya lewat warna (rail + ikon + teks).
- **Mode gelap**: tidak di v1.

## 12. Penanganan error dan keadaan kosong

- Setiap layar punya state: loading (skeleton), kosong (ajakan bertindak), error (penyebab + coba lagi), offline (jelaskan data mana yang tersedia).
- Error bisnis dari server ditampilkan apa adanya setelah diterjemahkan; `correlationId` tersedia di detail.
- Tidak ada toast untuk kesalahan yang butuh tindakan; gunakan inline/banner.

## 13. Testing

- **Unit**: cookie interceptor (set/clear), outbox (FIFO, coalesce in-place, klasifikasi retry, recovery finding ambigu), pemetaan error, parser model dengan fixture JSON, guard submit.
- **Widget**: login (validasi + error), daftar audit (loading/kosong/error), item (pilih jawaban, badge tertunda, tombol temuan), form temuan.
- **Manual E2E** ke API lokal: login → daftar → mulai → jawab → foto → temuan → submit; lalu ulangi dengan WiFi dimatikan di tengah pengisian dan nyalakan kembali.
- Tidak ada golden test di v1.

## 14. Fase pengiriman

Setiap fase diakhiri commit + push ke `main`.

1. **Repo & desain** — `.gitignore`, README, dokumen ini.
2. **Backend** — filter `mine=true` + test (commit terpisah di repo backend).
3. **Fondasi app** — scaffold, tema, router, API client + cookie, secure storage, splash, login, branding.
4. **Daftar & detail audit** — `mine=true`, filter status, cache daftar, detail plan, mulai audit.
5. **Checklist & jawaban** — cache execution, layar checklist, layar item, outbox `respond`, indikator sinkron.
6. **Bukti foto** — kamera/galeri, kompresi, antrean `evidence`, pratinjau.
7. **Temuan** — form, antrean `finding`, penanganan mode otomatis.
8. **Submit & profil** — guard antrean, ringkasan, submit, profil/logout.
9. **Pengerasan** — uji manual offline, perbaikan, README operasional.

## 15. Yang diserahkan ke builder

- Versi dependency yang dipin saat implementasi.
- `applicationId` final dan nama app (default `com.aims.mobile`, "AIMS Mobile") — konfirmasi sebelum rilis.
- Ikon aplikasi dan splash statis.
- Copy label status Indonesia (mengikuti istilah web).
- CI GitHub Actions (ditunda; v1 cukup commit + push).
- Release signing dan distribusi APK (di luar v1).

## 16. Risiko

| Risiko | Mitigasi |
|---|---|
| `mine=true` belum ter-deploy | Cek `/health` + perilaku filter sebelum uji app; dokumentasikan di README |
| Sesi 8 jam habis di tengah audit | Jawaban tetap lokal; login ulang lalu flush; jangan hapus outbox saat 401 |
| Server membuat temuan otomatis | Refresh item setelah respond; jangan tampilkan tombol temuan jika sudah ada |
| Retry temuan membuat duplikat | Cek `finding` di item sebelum retry; tandai ambigu sebagai `failed` bila perlu |
| Foto memenuhi storage | Kompresi + hapus file setelah upload sukses; tampilkan ukuran antrean |
| Cookie berubah menjadi Bearer di masa depan | Perubahan terisolasi di interceptor |
| WiFi putus saat submit | Submit online-only; antrean harus kosong; data tidak hilang |
| Device Android lama | Uji di satu HP mid-range; min SDK mengikuti default Flutter |
