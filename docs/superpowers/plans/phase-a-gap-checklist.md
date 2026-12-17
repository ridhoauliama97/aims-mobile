# Phase A Gap Checklist — Mobile PRD Alignment

Legend: `[x]` done and verified, `[~]` partial / basic version, `[ ]` not yet.

## Internal Audit
- [x] Rencana audit (program, unit, scope, auditor, jadwal) — existing
- [x] Mulai audit + checklist + evidence/catatan offline + temuan + submit/verifikasi — existing
- [x] Audit universe — `AuditReportScreen` read-only: entitas organisasi + bisnis proses (`/business-processes`) + cakupan rencana aktif; backend belum punya tabel/endpoint `audit_universe`/risk mapping/CRUD sehingga batasnya di backend
- [x] Approval tahunan — `AuditProgramsScreen`: daftar program + aktifkan/tutup (`audit_programs:update`); workflow approval multi-level tidak tersedia di backend
- [x] Cek konflik/ketersediaan jadwal — `ScheduleAuditSheet`: peringatan konflik auditor utama + unit auditee pada rencana aktif yang overlap, dengan konfirmasi; cek ruang tidak tersedia via API
- [x] Laporan audit native — `AuditReportScreen` in-app (ringkasan, universe/proses, daftar rencana, temuan audit); export/PDF butuh endpoint backend yang belum ada
- [x] Coverage/auditor load dashboard — `AuditDashboardScreen` dari daftar rencana (status, completion, overdue, beban auditor, cakupan unit; coverage per unit, belum per proses/risiko)
- [x] Edit teks pertanyaan + link/lepas ISO + pilih bank pertanyaan (draft template) — `ChecklistTemplateDetailScreen`
- [x] Metadata item checklist — edit bukti diharapkan, aktivitas terkait (master activity), wajib dijawab

## 5S
- [x] Jadwal, patroli, penilaian 5 domain, validasi skor/evidence, hitung skor, submit, verifikasi — existing
- [x] Ranking area — tampil di Dashboard 5S + tombol Hitung ranking (`five_s_rankings:create`; error backend ditampilkan bila rule belum dikonfigurasi)
- [x] Trend/dashboard 5S — Dashboard 5S + filter tahun + bagian Tren vs tahun lalu; belum grafik multi-tahun
- [x] Pengelolaan improvement terbuka/terlambat — Laporan 5S: temuan gap 5S terbuka/terlambat dari `/findings?source_module=5s`, tap ke detail temuan untuk tindak lanjut
- [x] Repeat issue — Laporan 5S: kriteria gap berulang di ≥2 penilaian dari assessment 5S
- [x] Laporan 5S — `FiveSReportScreen` (`five-s/report`): ringkasan, domain, ranking, jadwal, temuan gap, repeat issue
- [x] Konfigurasi kriteria/bobot/versi — `FiveSTemplatesScreen`/`FiveSTemplateDetailScreen` (`five-s/templates`): versi, draft/publish, kriteria add/edit/delete, bobot/max score/bukti wajib, konfigurasi skor domain/total/gap

## P3
- [x] Jadwal, penilaian domain, evidence offline, hitung skor, submit, verifikasi — existing
- [x] Coaching management — `P3CoachingScreen` (`p3/coaching`): daftar, buat, ubah, detail follow-up, tandai follow-up selesai; pembuatan follow-up baru belum ada endpoint backend
- [x] LSW berulang + follow-up missed activity — detail jadwal P3: atur/ubah/hapus pola berulang (`p3-schedule-recurrences`) dan Generate jadwal (`p3-schedules/:id/generate`); Laporan P3 menandai jadwal LSW terlewat
- [x] Dashboard trend/gap — Dashboard P3 + filter tahun + Tren vs tahun lalu; Laporan P3: gap/repeat gap & temuan P3
- [x] Laporan P3 — `P3ReportScreen` (`p3/report`): ringkasan, domain, pemantauan/peringkat pemimpin, jadwal + LSW terlewat, temuan gap, repeat gap, coaching/masalah
- [x] Kontrol privasi perbandingan person-level — dashboard/laporan dibatasi permission `p3_dashboard:read` + banner peringatan privasi + tampilan tingkat kerahasiaan jadwal; governance perbandingan lanjutan tetap di backend/web

## Temuan / NCR & CAPA
- [x] CRUD temuan, temuan manual/audit, bukti foto outbox, CAPA, root cause, due date, evidence, submit, verifikasi, effectiveness — existing
- [x] Metode RCA — field metode (5 Why/Fishbone/A3) bisa diisi di detail CAPA dan form cepat buat CAPA
- [x] Recurrence/reopen — aksi reopen tersedia di alur temuan; alur recurrence khusus belum ada field/endpoint di backend
- [x] Aging/dashboard CAPA — `CapaSummaryScreen` (status, aging, overdue, due ≤7 hari, menunggu verifikasi, sumber)
- [x] Laporan NCR/CAPA — `CapaSummaryScreen`: ringkasan/aging + register temuan/NCR (total/terbuka/terlambat/selesai + daftar); export/PDF butuh endpoint backend yang belum ada

## Lintas modul
- [~] Dashboard & KPI/ratio — 5S, P3, Audit, CAPA ringkasan sudah; KPI/ratio & executive dashboard belum
- [ ] Report Center native (tab Laporan masih eksternal, terblokir report-service)
- [ ] Notifikasi, persetujuan pusat, global search, saved views, export/print, komentar/mention, audit trail, bulk action, administrasi
- [x] Role & permission untuk fitur baru (dashboard & template checklist) + enforcement backend
- [x] Offline-first + outbox per user, tutorial

## Slice log
- P3: Laporan P3 (ringkasan, pemimpin, jadwal + LSW terlewat, gap/repeat gap, coaching/masalah, notice privasi), Tren vs tahun lalu, Coaching P3 (list/create/edit/detail/complete follow-up), jadwal berulang LSW (set/edit/delete + generate) di detail jadwal.
- 5S: Laporan 5S (ringkasan, jadwal, gap/improvement terbuka-terlambat, repeat issue), Tren vs tahun lalu di Dashboard 5S, Template 5S (versi, kriteria/bobot, scoring config, draft/publish).
- Internal Audit: Program Audit (`audits/programs`), Laporan & Universe Audit (`audits/report`), advisory cek konflik jadwal auditor, metadata item checklist (bukti diharapkan, aktivitas, wajib).
- Dashboard 5S & P3 koordinator (`five-s/dashboard`, `p3/dashboard`) + filter tahun; tombol hitung ranking 5S.
- Ringkasan NCR & CAPA (`capa/summary`, aging + overdue + waiting).
- Dashboard Audit (`audits/dashboard`, beban auditor + cakupan unit + overdue).
- Checklist template: edit pertanyaan, kaitkan/lepas ISO, pilih bank pertanyaan saat tambah.
- Ringkasan NCR & CAPA (`capa/summary`, aging + overdue + waiting).
- Dashboard Audit (`audits/dashboard`, beban auditor + cakupan unit + overdue).
- Checklist template: edit pertanyaan, kaitkan/lepas ISO, pilih bank pertanyaan saat tambah.
