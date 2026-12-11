# AIMS Mobile — 5S v1

Tanggal: 11 Desember 2026
Status: draft untuk approval

## 1. Intent

Modul kedua AIMS Mobile: petugas lapangan menjalankan **patroli dan penilaian 5S** dari tablet/HP Android, termasuk saat koneksi putus-putus. Scope yang disetujui adalah **opsi 2**: assessor menyelesaikan alur sampai **Hitung Skor**. Verifikasi/`complete` dan evaluasi gap tetap di web karena hanya koordinator yang menjalankannya.

Modul ini memakai fondasi Audit Internal v1: sesi cookie, cache per user, outbox, kompresi foto, banner sinkron, dan tema visual AIMS. Yang baru adalah beranda modul, daftar jadwal 5S, detail jadwal, layar penilaian bertahap, dan operasi outbox khusus 5S.

## 2. Pengguna dan konteks

- **Pengguna utama:** 5S Assessor (role quality `FIVE_S_ASSESSOR`) di area produksi/gudang/kantor.
- **Konteks:** berdiri di area kerja, sering memakai sarung tangan, cahaya terang atau redup, WiFi perusahaan tidak selalu stabil, tablet/HP Android.
- **Tugas utama:** melihat jadwal yang ditugaskan, memulai patroli, mencatat kondisi + foto, memberi skor/kesesuaian per kriteria, lalu menghitung skor.
- **Yang tidak dikerjakan di lapangan:** membuat jadwal, mengubah template, verifikasi efektivitas, ranking, dashboard, dan membuat temuan dari gap. Semua itu di web.

## 3. Goals

1. Assessor bisa melihat jadwal 5S yang ditugaskan kepadanya, dengan status yang jelas.
2. Assessor bisa memulai patroli, mencatat observasi dan foto per kriteria, lalu melanjutkan ke penilaian lima domain.
3. Assessor bisa mengisi skor, hasil kesesuaian, alasan tidak berlaku, dan ringkasan bukti; aplikasi memvalidasi kelengkapan sebelum Hitung Skor.
4. Semua input item dan foto masuk outbox per user dan tersinkron otomatis; transisi `start`/`assess`/`calculate` online-only.
5. Pengguna bisa berpindah modul lewat beranda yang jelas (Audit, 5S, P3, CAPA).
6. Tampilan konsisten dengan identitas AIMS dan nyaman dipakai di lapangan.

## 4. Non-goals (v1)

- Tidak ada perubahan backend.
- Tidak ada `complete`, `evaluate_gaps`, ranking, dashboard, template, atau pembuatan jadwal di mobile.
- Tidak ada push notification, iOS, atau mode gelap.
- Tidak ada pembuatan temuan manual dari mobile 5S. Temuan dari gap tetap dibuat oleh proses web.
- Tidak ada wizard multi-layar terpisah; alur memakai satu layar penilaian bertahap.

## 5. Anti-goals

- Tampilan 5S yang hanya menyalin layar checklist audit dengan judul berbeda.
- Data entry online-only yang kehilangan input saat WiFi putus.
- Baru memberi tahu kekurangan di akhir saat server menolak Hitung Skor; validasi harus terlihat sebelum aksi.
- Menambah warna aksen baru per modul; satu aksen biru AIMS untuk seluruh app.
- Kartu dekoratif, gradien, atau ilustrasi yang tidak membantu assessor.

## 6. Constraints

- **Stack:** Flutter + Material 3, Riverpod, go_router, Dio, `flutter_secure_storage`, `connectivity_plus`, `image_picker`, `flutter_image_compress`, `path_provider`, `uuid`, `intl`. Tidak ada dependency baru untuk v1.
- **Backend:** API 5S yang ada; tidak ada endpoint baru.
- **Sumber kebenaran backend:** `Z:/aims/aims` (share yang dipakai API di `192.168.11.2:3200`), bukan checkout `D:/Projects/panen/aims`. Kontrak sudah diverifikasi di source + DB live: `updateItemSchema` menerima `conformity_result`, `applicability_justification`, `objective_evidence_summary`; `five_s_criteria` punya `acceptance_criteria`, `evidence_required`, `evidence_guidance`; `calculate` memvalidasi skor, kesesuaian, alasan tidak berlaku, catatan gap, bukti + ringkasan bukti; field konteks ada di `five_s_schedules`/`five_s_assessments`.
- **Aturan tahap backend:**
  - `in_progress`: hanya `remarks` dan `objective_evidence_summary` yang boleh diubah; `score`/`is_gap`/`conformity_result`/`applicability_justification` ditolak.
  - `assessment`: `score`, `conformity_result`, `applicability_justification`, `remarks`, `objective_evidence_summary` boleh diubah.
  - `calculate` memvalidasi skor wajib, kesesuaian wajib, alasan tidak berlaku, catatan untuk gap, bukti + ringkasan bukti untuk kriteria yang mewajibkan bukti, dan scoring config.
- **Data uji:** belum ada area 5S, jadwal, maupun role 5S untuk admin. Perlu disiapkan sebelum uji perangkat.
- **Visual:** identitas AIMS yang sudah ada (navy, biru, Barlow, kartu bergaris). Bukan redesign.
- **Aksesibilitas:** target sentuh 48dp, kontras 4.5:1, label form, dukungan TalkBack, safe area, text scaling.
- **Release:** APK rilis sudah ada; modul 5S akan masuk build berikutnya.

## 7. Pendekatan yang dipilih

Tiga keputusan, semuanya **A**:

### 7.1 Pintu masuk modul — Beranda modul

Setelah login pengguna masuk ke `/home`: kartu modul Audit Internal dan 5S (aktif), P3 dan CAPA (segera). Audit dan 5S punya daftar sendiri.

- **Kenapa:** skalabel untuk empat modul, tiap modul punya konteks, dan pengguna lapangan tidak perlu menghafal tab.
- **Tradeoff:** satu tap tambahan ke Audit.
- **Alternatif yang ditolak:** bottom nav (sesak saat P3/CAPA masuk), switcher di app bar Audit (modul lain tersembunyi).

### 7.2 Bentuk alur 5S — Satu layar penilaian bertahap

Daftar jadwal → detail jadwal → layar penilaian. Field di kartu kriteria berubah sesuai status assessment; action bar bawah berisi aksi transisi yang tersedia.

- **Kenapa:** status backend sudah menjadi sumber kebenaran; satu layar menghindari duplikasi state dan lebih tahan offline.
- **Tradeoff:** layar panjang; diatasi dengan rail lima domain dan navigasi scroll.
- **Alternatif yang ditolak:** wizard Patroli → Penilaian → Skor (layar dan state ganda, lebih repot saat offline).

### 7.3 Offline — Perluas outbox yang ada

Tambah `module` dan `kind` baru pada outbox: `fiveSItem` (coalesce per item) dan `evidence` dengan path 5S. Satu banner, satu sync engine, satu mekanisme retry.

- **Kenapa:** kode audit sudah teruji; duplikasi sync engine menambah risiko dan UI ganda.
- **Tradeoff:** sync engine menjadi sadar modul.
- **Alternatif yang ditolak:** outbox terpisah (duplikasi), online-only (melanggar kebutuhan lapangan).

## 8. Arsitektur

### 8.1 Rute dan navigasi

```
/splash
/login
/home                         Beranda modul
/audits                       Daftar Audit Saya (existing)
/audits/:planId               Detail audit (existing)
/executions/:id               Checklist (existing)
/executions/:id/items/:itemId Item audit (existing)
/five-s                       Jadwal 5S Saya
/five-s/schedules/:id         Detail jadwal 5S
/five-s/assessments/:id       Penilaian 5S
/profile                      Profil (existing)
```

- Redirect setelah sesi authenticated: `/home` (bukan `/audits`).
- Audit list dibuka dengan `context.push('/audits')` sehingga tombol back kembali ke beranda.
- 5S memakai pola yang sama: list → detail → assessment, dengan back yang konsisten.
- Aksi transisi tidak memakai `replace`; setelah `start`, detail di-refresh lalu push ke assessment.
- Profil tetap dapat diakses dari beranda dan daftar modul.

### 8.2 Lapisan data

```
lib/data/models/five_s_schedule.dart
lib/data/models/five_s_assessment.dart
lib/data/models/five_s_item.dart
lib/data/api/five_s_api.dart
lib/data/repositories/five_s_repository.dart
lib/data/cache/five_s_cache.dart
lib/features/home/home_screen.dart
lib/features/five_s/five_s_list_screen.dart
lib/features/five_s/five_s_list_controller.dart
lib/features/five_s/five_s_schedule_screen.dart
lib/features/five_s/five_s_schedule_controller.dart
lib/features/five_s/five_s_assessment_screen.dart
lib/features/five_s/five_s_assessment_controller.dart
lib/features/five_s/widgets/domain_rail.dart
lib/features/five_s/widgets/criterion_card.dart
lib/features/five_s/widgets/five_s_status.dart
```

UI tidak memanggil Dio langsung. Repository memakai cache + outbox.

### 8.3 API mapping

| Kebutuhan | Endpoint |
|---|---|
| Daftar jadwal milik saya | `GET /five-s-schedules?assessor_user_id=<me>&page_size=50` |
| Detail jadwal | `GET /five-s-schedules/:id` |
| Mulai patroli | `POST /five-s-schedules/:id/transitions/start` body `{}` |
| Detail assessment | `GET /five-s-assessments/:id` |
| Update item | `PATCH /five-s-assessment-items/:id` |
| Mulai penilaian lima domain | `POST /five-s-schedules/:id/transitions/assess` body `{}` |
| Hitung skor | `POST /five-s-schedules/:id/transitions/calculate` body `{}` |
| Bukti item | `GET/POST /five-s-assessment-items/:id/evidence?evidence_role=before\|after\|evidence` |
| Hapus bukti | `DELETE /five-s-assessment-items/:id/evidence/:attachmentId` |
| Lookup area | `GET /five-s-areas?page_size=500` (berisi `area_code`, `area_name`) |

Catatan:
- Tidak ada endpoint `mine`; daftar difilter dengan `assessor_user_id` milik user yang login. Backend tetap menggabungkannya dengan `scopeUnitFilter`.
- `GET /five-s-schedules` mengembalikan baris jadwal mentah; nama area diambil dari lookup `five-s-areas` dan di-cache.
- Aksi transisi difilter di app hanya ke `start`, `assess`, `calculate`; `complete` dan `evaluate_gaps` tidak ditampilkan meskipun backend mengembalikannya.

### 8.4 Model data

**FiveSScheduleSummary**
- `id`, `title`, `status`, `scheduledStart`, `fiveSAreaId`, `organizationUnitId`, `assessorUserId`.
- Label area dari lookup `fiveSAreas`.

**FiveSScheduleDetail**
- Semua field summary + `area`, `patrol`, `assessment`, `actions`.
- `area` berisi `area_id`; label memakai lookup.
- `assessment` berisi `id`, `assessment_no`, `status`, `total_score`.
- `actions`: `action_code`, `name`, `to_state_code`, `requires_comment`.

**FiveSAssessment**
- `id`, `assessmentNo`, `status`, `totalScore`, `fiveSScheduleId`, `completedAt`.
- `patrol`: `patrolNo`, `patrolledAt`.
- `domains`: `id`, `code`, `name`, `sequenceNo`.
- `scores`: `fiveSDomainId`, `score`.
- `items`: daftar item di bawah.
- Field konteks: `assessmentObjective`, `successCriteria`, `evidenceExpectation`, `riskContext`.

**FiveSItem**
- `id`, `domainId`, `criterion`:
  - `criterionNo`, `description`, `maxScore`, `weight`, `isRequired`, `evidenceRequired`, `acceptanceCriteria`, `evidenceGuidance`.
- `score`, `isGap`, `remarks`, `conformityResult`, `applicabilityJustification`, `objectiveEvidenceSummary`, `evidenceCount`, `finding`.

`isGap` hanya ditampilkan (badge), tidak diedit di mobile; server menurunkannya dari `conformity_result`/`calculate`.

Angka dari Prisma Decimal datang sebagai string; parse ke `double?` di model. Tanggal ISO di-parse ke `DateTime`.

### 8.5 Cache

Lokasi per user, mengikuti `AuditCache`:

```
users/<userId>/five-s/schedules.json
users/<userId>/five-s/schedules/<scheduleId>.json
users/<userId>/five-s/assessments/<assessmentId>.json
users/<userId>/five-s/areas.json
```

- Tulis atomik lewat `LocalStore`.
- Buka daftar/detail: tampilkan cache dulu, refresh di latar belakang jika online.
- Jika offline dan cache tidak ada: empty state dengan penjelasan + tombol coba lagi.
- Setelah update item lokal/sukses, cache assessment diperbarui agar UI konsisten.

### 8.6 Outbox dan sinkronisasi

Perluasan `OutboxOperation`:

- `module`: `audit` (default) | `fiveS`.
- `kind`: `respond` | `finding` | `evidence` | `fiveSItem`.
- Untuk 5S: `executionId` = `assessmentId`, `entityId` = `itemId`.
- `evidenceRole` untuk operasi evidence 5S (`before`/`after`/`evidence`).

Operasi:

| Operasi | Endpoint | Coalesce | Catatan |
|---|---|---|---|
| `fiveSItem` | `PATCH /five-s-assessment-items/:id` | satu per item; payload digabung | Hanya field yang valid untuk tahap saat ini |
| `evidence` | `POST /five-s-assessment-items/:id/evidence?evidence_role=...` | tidak | `Idempotency-Key` disimpan |
| `start`/`assess`/`calculate` | transisi | tidak | Online-only, tidak masuk antrean |

Aturan flush:
- **Flush per modul:** operasi audit dan 5S diproses terpisah; failed head di satu modul tidak memblokir modul lain. Di dalam satu modul, FIFO.
- `fiveSItem` sukses → update cache assessment (merge field item) → hapus operasi.
- `evidence` 5S sukses → update `evidenceCount` item di cache → hapus file media → hapus operasi.
- Gagal jaringan/5xx → hentikan flush modul itu, status menunggu koneksi.
- 400/409/422 → tandai `failed`, tampilkan di sheet Sinkronisasi dengan Coba lagi/Buang.
- **Edit setelah gagal:** edit item berikutnya menggabungkan payload ke operasi `fiveSItem` yang sama dan mereset `failed`/`lastError` (tidak membuat operasi baru).
- **Buang:** hapus operasi lalu refetch assessment dari server; cache item kembali ke nilai server, bukan nilai edit lokal.
- 401 → minta login ulang; antrean tidak dihapus.
- `assess` dan `calculate` hanya aktif jika tidak ada operasi tertunda untuk assessment tersebut dan sinkron berhasil.
- `start` hanya online.

Perubahan `SyncOutcome`:
- Tambah `changedFiveSAssessmentIds` agar `SyncController` meng-invalidate `fiveSAssessmentControllerProvider` tanpa mengganggu provider audit.

### 8.7 Media dan bukti

- Reuse `MediaPicker`, `MediaStorage`, kompresi 1600px/quality 80.
- Nama file: `five-s-<itemId>-<timestamp>.jpg`.
- Per item, tampilkan strip thumbnail + tombol Kamera/Galeri.
- Pilihan peran bukti: **Sebelum**, **Sesudah**, **Bukti lain** (default `evidence`).
- Hapus hanya untuk foto yang belum terunggah.
- Setelah upload sukses, tampilkan bukti dari server (jumlah + thumbnail).

### 8.8 State dan controller

- `fiveSListControllerProvider`: AsyncNotifier, refresh/loadMore, cache.
- `fiveSScheduleControllerProvider(id)`: detail jadwal + aksi.
- `fiveSAssessmentControllerProvider(id)`: assessment, update item, transisi.
- `fiveSAreasProvider`: FutureProvider lookup area, cache.
- `syncControllerProvider` diperluas untuk operasi 5S.
- Item update lokal: update cache + state segera; outbox berjalan di belakang.
- Debounce catatan 500ms seperti audit.

## 9. Aturan tahap dan transisi

### 9.1 Status jadwal

| Status | Label | Tab daftar | Aksi assessor |
|---|---|---|---|
| `planned` | Direncanakan | Akan datang | tidak ada |
| `scheduled` | Dijadwalkan | Akan datang | Mulai Patroli |
| `in_progress` | Berjalan | Berjalan | Mulai Penilaian Lima Domain |
| `assessment` | Penilaian | Berjalan | Hitung Skor |
| `score_calculation` | Hitung Skor | Berjalan | menunggu verifikasi |
| `completed` | Selesai | Selesai | tidak ada |
| `gap_evaluated` | Evaluasi Gap | Selesai | tidak ada |

### 9.2 Field per tahap

**Patroli (`in_progress`)**
- Catatan pengamatan (`remarks`).
- Ringkasan bukti objektif (`objective_evidence_summary`).
- Foto (peran sebelum/sesudah/bukti lain).
- Tidak ada input skor/kesesuaian. Tampilkan info: "Skor diisi pada tahap penilaian lima domain."

**Penilaian (`assessment`)**
- Skor (`score`, 0..max).
- Hasil kesesuaian (`conformity_result`: Sesuai / Sebagian sesuai / Tidak sesuai / Tidak berlaku).
- Alasan tidak berlaku (`applicability_justification`) jika Tidak berlaku.
- Catatan pengamatan (`remarks`).
- Ringkasan bukti objektif (`objective_evidence_summary`).
- Foto.
- Kriteria dengan `finding` menampilkan label read-only `FND-… · status`; tidak ada layar detail temuan di v1 (detail dibuka di web).

### 9.3 Guard Hitung Skor

Sebelum memanggil `calculate`, app menghitung kekurangan dari assessment yang ada:

- kriteria wajib belum punya skor (kecuali Tidak berlaku);
- kriteria wajib belum punya hasil kesesuaian;
- Tidak berlaku tanpa alasan;
- Sebagian sesuai/Tidak sesuai tanpa catatan;
- kriteria yang mewajibkan bukti tanpa foto atau tanpa ringkasan bukti;
- scoring config tidak tersedia (tampilkan pesan server).

Jika ada kekurangan, tampilkan bottom sheet "Lengkapi sebelum hitung skor" berisi daftar domain + nomor kriteria + alasan. Tap item menutup sheet dan scroll ke kartu kriteria. Tombol Hitung Skor tetap aktif untuk membuka daftar kekurangan; API `calculate` hanya dipanggil jika daftar kosong.

### 9.4 Guard transisi

- `start`: online-only; jika offline tampilkan "Butuh koneksi untuk memulai patroli."
- `assess`: online-only; jika ada catatan/foto kosong, konfirmasi "Belum ada catatan atau foto. Tetap lanjut?" (tidak memblokir).
- `calculate`: online-only; outbox untuk assessment ini harus kosong dan sinkron sukses; guard §9.3 harus kosong.

## 10. Desain UI

### 10.1 Arah visual

**Authority: preserve.** Ini extension dari identitas AIMS yang sudah ada, bukan redesign. Hasil pencarian design system generik (teal/Plus Jakarta Sans) tidak dipakai karena akan memutus identitas dan melanggar aturan satu aksen.

**Thesis:** alat patroli lapangan yang tenang dan presisi. Satu elemen yang diingat: **rail lima domain** dengan nomor 1–5, karena 5S memang urutan. Sisanya kartu informasi yang tenang, tanpa dekorasi.

**Design dials:** variance rendah (konsisten untuk alat operasional), motion rendah (platform default + satu animasi rail), density sedang-tinggi (checklist lapangan).

**Anti-slop check:**
- satu aksen: biru `#2563EB`;
- satu keluarga abu-abu: slate dingin;
- shape lock: kartu 12, input 12, tombol 12, badge pill;
- tanpa emoji, gradien, glassmorphism, atau shadow dekoratif;
- status selalu teks + warna, bukan warna saja;
- label aksi konsisten: "Mulai Patroli", "Mulai Penilaian Lima Domain", "Hitung Skor".

### 10.2 Token

| Peran | Nilai |
|---|---|
| App bar / navy | `#1E3A5F` |
| Aksen / primary | `#2563EB` |
| Latar | `#F8FAFC` |
| Permukaan | `#FFFFFF` |
| Border | `#E2E8F0` |
| Teks utama | `#0F172A` |
| Teks sekunder | `#334155` |
| Muted | `#64748B` |
| Sukses / sesuai | `#16A34A` |
| Gagal / tidak sesuai | `#DC2626` |
| Pending / sebagian | `#D97706` |
| Tidak berlaku | `#64748B` |

Tipografi: Barlow (body/UI), Barlow Semi Condensed (judul/app bar), IBM Plex Mono (nomor kriteria, skor, meta). Tidak ada font baru.

Spacing: 4/8/12/16/24/32. Radius: 12 untuk kartu/input/tombol, 999 untuk badge. Elevation 0; garis border.

### 10.3 Beranda modul

```
┌──────────────────────────────────┐
│ AIMS                       (profil)│ navy
├──────────────────────────────────┤
│ Halo, Admin                      │
│ Pilih modul kerja lapangan.      │
│                                  │
│ ┌──────────────┐ ┌─────────────┐ │
│ │ [icon]       │ │ [icon]      │ │
│ │ Audit        │ │ 5S          │ │
│ │ Internal     │ │ Patroli &   │ │
│ │ Checklist &  │ │ penilaian   │ │
│ │ temuan       │ │             │ │
│ └──────────────┘ └─────────────┘ │
│ ┌──────────────┐ ┌─────────────┐ │
│ │ P3  [Segera] │ │ CAPA[Segera]│ │
│ └──────────────┘ └─────────────┘ │
└──────────────────────────────────┘
```

- Grid 2 kolom, gap 12, kartu minimal 132dp.
- Ikon Material 24dp di kotak tint biru 10%, radius 12.
- Kartu P3/CAPA disabled, badge "Segera", warna muted.
- Tidak ada hero, gradien, atau angka besar.
- App bar navy, judul "AIMS", ikon profil.

### 10.4 Daftar 5S

```
┌──────────────────────────────────┐
│ ← 5S Saya                  (profil)│
│ [Akan datang] [Berjalan] [Selesai]│
├──────────────────────────────────┤
│▌ AREA PRODUKSI A                 │
│  Patroli 5S — Line 1             │
│  12 Des 2026            Dijadwalkan│
├──────────────────────────────────┤
│▌ AREA GUDANG B                   │
│  Patroli 5S — Rak B3             │
│  10 Des 2026              Berjalan │
└──────────────────────────────────┘
```

- Kartu full-width, border, bar status 4dp di kiri (warna status).
- Baris 1: area (labelSmall, mono? Barlow label) + StatusBadge.
- Baris 2: judul (titleMedium, fallback "Patroli 5S").
- Baris 3: tanggal (bodySmall).
- Tap → detail.
- Tab difilter di client; "Semua" tidak ditampilkan agar fokus.
- Empty state: "Belum ada jadwal 5S untuk Anda." + "Muat ulang".
- Pull-to-refresh + banner sinkron.

### 10.5 Detail jadwal

```
┌──────────────────────────────────┐
│ ← Detail Jadwal 5S               │
├──────────────────────────────────┤
│ AREA PRODUKSI A        [Dijadwalkan]│
│ Patroli 5S — Line 1              │
│ 12 Des 2026 · 09:00              │
│                                  │
│ Tujuan assessment                │
│ ...                              │
│ Kriteria keberhasilan            │
│ ...                              │
│ Ekspektasi bukti                 │
│ ...                              │
│ Konteks risiko                   │
│ ...                              │
│                                  │
│ Patroli & penilaian              │
│ Patroli PT-... · 12 Des 09:12    │
│ Assessment AE-...  [Berjalan]    │
│ Skor total: -                    │
│ [ Buka Penilaian ]               │
├──────────────────────────────────┤
│ [ Mulai Patroli ]                │ bottom bar
└──────────────────────────────────┘
```

- Satu kartu ringkasan + satu kartu konteks + satu kartu patroli/penilaian.
- Bottom bar hanya muncul jika ada aksi; jika tidak, tampilkan status.
- `start` sukses → refresh detail → push assessment.

### 10.6 Layar penilaian

```
┌──────────────────────────────────┐
│ ← AE-2026-0003                   │
│ Area Produksi A · Berjalan       │
│ [1 Sort][2 Set in Order][3 Shine]│ rail
├──────────────────────────────────┤
│ Tahap patroli                    │
│ Catat kondisi dan foto. Skor diisi│
│ pada tahap penilaian lima domain. │
│                                  │
│ Sort                        2/5  │
│ ┌──────────────────────────────┐ │
│ │ 1  Barang tidak perlu...     │ │
│ │ maks 4 · wajib               │ │
│ │ Kriteria penerimaan: ...     │ │
│ │ Bukti wajib: ...             │ │
│ │ Catatan pengamatan           │ │
│ │ [ ...                    ]   │ │
│ │ Ringkasan bukti objektif     │ │
│ │ [ ...                    ]   │ │
│ │ [foto][foto] [Kamera][Galeri]│ │
│ └──────────────────────────────┘ │
├──────────────────────────────────┤
│ [ Mulai Penilaian Lima Domain ]  │
└──────────────────────────────────┘
```

- Rail lima domain: nomor + nama pendek; segmen aktif biru, selesai biru muda/cek, belum abu.
- Tap segmen scroll ke domain (250ms ease-out, hormati reduced motion).
- Kartu kriteria: nomor mono, badge wajib/opsional, maks skor mono, deskripsi, kotak kriteria penerimaan, bukti wajib, field sesuai tahap, strip foto, label temuan (tanpa link).
- Bottom bar `SafeArea`, tombol 52dp; disabled saat sync pending.
- Stage banner berubah teks sesuai status.
- Setelah `calculate`, tampilkan skor per domain + total di header; action bar menjadi "Menunggu verifikasi koordinator."

### 10.7 State, motion, aksesibilitas

- Loading: skeleton kartu (bukan spinner penuh layar).
- Empty: ikon + kalimat + aksi.
- Error: inline di bawah section + "Coba lagi"; error server ditampilkan dengan pesan yang bisa dibaca.
- Offline: banner "Mode offline — data tersimpan"; operasi baru tetap masuk antrean.
- Pending: badge "Menunggu sinkron" per item + banner global.
- Motion: press feedback InkWell; rail indicator 200ms; scroll-to-domain 250ms; tidak ada animasi masuk halaman. `MediaQuery.disableAnimations` → cross-fade/none.
- A11y: 48dp touch, label form, `Semantics` untuk rail/progress, kontras 4.5:1, urutan fokus, TalkBack, text scaling tanpa clipping.

### 10.8 Alur skill UI per layar

Setiap layar melewati urutan yang sama:

1. **frontend-design** — brief inference (pengguna, tugas, konteks), pilih satu elemen signature, tolak default generik.
2. **ui-taste** — cek anti-slop (aksen, radius, emoji, gradien, label ganda), motion law, state cycle lengkap.
3. **ui-design** — engineering: tema, a11y, responsive, performa list, state.
4. **ui-ux-pro-max** — query touch target, form validation, navigation; terapkan 48dp, validasi on blur, go_router.
Tidak memakai Sleek/design-mobile-apps. Target visual = design system AIMS yang sudah ada + screenshot perangkat nyata. Tidak ada mockup eksternal yang diklaim.

## 11. Error, empty, dan recovery

| Kejadian | Perilaku |
|---|---|
| Offline saat buka daftar | Cache + banner offline; jika kosong, empty state + coba lagi |
| Offline saat start | Tombol disabled + pesan butuh koneksi |
| Offline saat assess/calculate | Tombol disabled + pesan sinkronkan dulu |
| Outbox gagal 400/409/422 | Tandai failed; edit item menggabungkan payload dan mereset failed; "Buang" menghapus operasi + refetch assessment; modul lain tetap flush |
| Item 5S gagal sinkron | Badge "Gagal disinkronkan" di kartu + aksi Coba lagi/Buang; cache tetap nilai lokal sampai dibuang |
| 401 | Hentikan flush, login ulang, antrean tetap |
| Scoring config tidak ada | Pesan "Konfigurasi skor belum tersedia. Hubungi koordinator." |
| Kriteria wajib belum lengkap | Bottom sheet daftar kekurangan + scroll ke item |
| Bukti wajib belum ada | Guard Hitung Skor menampilkan kriteria terkait |
| Assessment sudah dihitung | Layar read-only + skor domain/total |
| Jadwal bukan milik user | 404/403 dari server → pesan "Jadwal tidak ditemukan atau bukan tugas Anda." |

## 12. Testing

- **Unit:** parsing model (Decimal string, tanggal), guard Hitung Skor (semua kombinasi kekurangan), coalesce `fiveSItem`, stage-aware payload.
- **Widget:** kartu kriteria per tahap, rail lima domain, action bar disabled saat pending, empty/error states.
- **Repository/outbox:** update lokal + flush sukses, gagal 400 → failed, evidence 5S path + role, cache per user.
- **Recovery:** edit setelah gagal menggabungkan payload ke operasi yang sama; "Buang" refetch assessment; failed 5S tidak memblokir flush audit.
- **Integration HTTP:** mapping 401/400/409, start/assess/calculate.
- **Manual E2E di tablet:**
  1. login admin dengan role 5S Assessor;
  2. buka beranda → 5S → jadwal uji;
  3. Mulai Patroli → isi catatan + 2 foto;
  4. Mulai Penilaian → isi skor/kesesuaian/alasan/bukti;
  5. Hitung Skor → skor domain tampil;
  6. ulangi sebagian dengan WiFi dimatikan, lalu nyalakan dan cek sinkron;
  7. cek daftar dan status di web.
- **Visual:** screenshot tiap layar di tablet, bandingkan dengan design doc dan identitas AIMS yang ada.

## 13. Data uji yang perlu disiapkan

1. Assign role `FIVE_S_ASSESSOR` (dan `FIVE_S_COORDINATOR` untuk admin) ke user uji.
2. Buat satu `areas` master (kode + nama), lalu satu `five_s_areas` yang menunjuk area tersebut dan template `Penilaian 5s`.
3. Pastikan template version published punya `scoring_config` dan 25 kriteria.
4. Buat satu `five_s_schedule` untuk admin sebagai assessor, dengan `scheduled_start`, objective, success criteria, evidence expectation, risk context.
5. Transisi `schedule` (koordinator) agar status `scheduled`.
6. Setelah app start, assessment dan 25 item dibuat otomatis.

Data ini disiapkan lewat API/DB saat implementasi; tidak masuk kode app.

## 14. Fase pengiriman

Setiap fase diakhiri commit + push ke `main`.

1. **Fondasi 5S** — model, API client, cache, lookup area, status label.
2. **Beranda & rute** — `/home`, kartu modul, redirect, back behavior.
3. **Daftar & detail jadwal** — list, tabs, detail, start, cache.
4. **Layar penilaian** — rail domain, kartu kriteria, stage-aware fields, update lokal.
5. **Outbox 5S** — `fiveSItem`, evidence 5S, sync engine, banner/badge.
6. **Hitung skor** — guard, bottom sheet kekurangan, transisi, skor domain.
7. **Pengerasan** — offline, error, a11y, screenshot, uji tablet.

## 15. Risiko

| Risiko | Mitigasi |
|---|---|
| Data uji 5S kosong (area/jadwal/role) | Siapkan §13 sebelum uji perangkat |
| Scoring config tidak ada | Cek template version published; pesan jelas |
| Aturan tahap backend berbeda dari asumsi UI | Field stage-aware mengikuti §9.2; test payload per tahap |
| Outbox audit dan 5S saling mengganggu | `module` eksplisit + test isolasi antrean |
| Transisi offline menghilangkan data | Transisi online-only; item/foto tetap di antrean |
| Layar panjang di tablet | Rail domain + scroll-to-section; bottom bar tetap terlihat |
| Identitas visual pecah | Satu aksen, satu grey family, shape lock; screenshot review |
| Tidak ada mockup eksternal | Target visual = design system AIMS + screenshot perangkat; review visual dilakukan saat layar sudah jalan |

## 16. Yang diserahkan ke builder

- Nama ikon Material untuk tiap modul.
- Copy label status Indonesia (mengikuti istilah web).
- Detail animasi rail (curve/duration) jika platform default terasa kurang.
- Urutan field dalam kartu kriteria (catatan sebelum ringkasan bukti) — boleh disesuaikan dengan hasil uji lapangan.
- Apakah tab "Semua" perlu ditambahkan; default v1 tanpa "Semua".
- Detail visual rail domain dan kartu kriteria setelah screenshot perangkat pertama.

## 17. Keputusan yang sudah diambil

- Scope opsi 2: berhenti di Hitung Skor; `complete`/gap di web.
- Beranda modul, bukan bottom nav.
- Satu layar penilaian bertahap, bukan wizard.
- Perluas outbox yang ada.
- Tidak ada perubahan backend; sumber kebenaran `Z:/aims/aims` + DB live.
- `is_gap` read-only di mobile; temuan ditampilkan inline tanpa layar detail.
- Flush per modul; edit setelah gagal menggabungkan payload; "Buang" refetch assessment.
- Identitas visual AIMS dipertahankan; rail lima domain menjadi elemen signature.
