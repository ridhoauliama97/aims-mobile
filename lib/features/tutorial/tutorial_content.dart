class TutorialStep {
  const TutorialStep({
    required this.index,
    required this.total,
    required this.title,
    required this.description,
  });

  final int index;
  final int total;
  final String title;
  final String description;

  bool get isLast => index == total;

  String get counter =>
      '${index.toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}';
}

const tutorialSteps = [
  TutorialStep(
    index: 1,
    total: 5,
    title: 'Beranda',
    description: 'Mulai dari sini: ringkasan kerja dan modul Anda.',
  ),
  TutorialStep(
    index: 2,
    total: 5,
    title: 'Status pekerjaan',
    description: 'Lihat jumlah tugas per modul dan statusnya.',
  ),
  TutorialStep(
    index: 3,
    total: 5,
    title: 'Tugas terakhir',
    description: 'Pembaruan terakhir di hari kerja sebelumnya.',
  ),
  TutorialStep(
    index: 4,
    total: 5,
    title: 'Laporan',
    description: 'Katalog report untuk modul yang tersedia bagi Anda.',
  ),
  TutorialStep(
    index: 5,
    total: 5,
    title: 'Profil',
    description: 'Sinkronisasi, versi, panduan ini, dan keluar.',
  ),
];
