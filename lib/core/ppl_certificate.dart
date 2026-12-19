/// Gerbang sertifikat PPL (perintah Sandi 2026-12-19):
/// sertifikat TIDAK boleh keluar begitu saja. Urutan wajib:
/// 1. masa PPL selesai + jurnal mingguan lengkap + laporan lengkap,
/// 2. guru pamong memberi penilaian lalu menyetujui kelulusan,
/// 3. kepala sekolah mengesahkan — ATAU jalan bypass resmi
///    bila kepsek sibuk: kepsek mendelegasikan pengesahan ke
///    guru pamong/admin, atau pamong mengajukan bypass dengan
///    alasan, kepsek menyetujui, lalu yang diberi delegasi
///    mengesahkan atas nama kepsek. Bypass diam-diam DILARANG:
///    semua tercatat audit log + notifikasi ke kepsek.
/// 4. baru sertifikat bisa dilihat/dicetak/diunduh peserta.
///
/// Field server yang didukung (API_REQUEST.md butir 10):
/// `certificate_status` (locked|waiting_mentor|waiting_principal|
/// approved|issued), `period_completed`, `journals_completed`
/// (atau `journal_count`/`journal_required`), `report_completed`
/// (atau `report_submitted_at`), `assessment_completed` /
/// `final_score`, `mentor_approved_at`, `principal_approved_at`,
/// `certificate_url`. Walau `certificate_url` sudah dikirim
/// server, aplikasi tetap mengunci sampai persetujuan pamong +
/// pengesahan kepsek ada.
class PplCertificateRequirement {
  final String key;
  final String label;
  final String hint;
  final bool done;
  const PplCertificateRequirement(this.key, this.label, this.hint, this.done);
}

class PplCertificateGate {
  final List<PplCertificateRequirement> requirements;
  final String certificateUrl;

  /// Delegasi pengesahan aktif dari kepala sekolah.
  final bool delegationActive;
  final String delegatedToName;

  /// Pengesahan dilakukan atas delegasi (bukan kepsek langsung).
  final bool endorsedViaDelegation;
  final String endorsedByName;

  /// Status pengajuan bypass: '' | pending | approved | rejected.
  final String bypassStatus;
  final String bypassReason;

  /// Metadata sertifikat terbit (QR validasi + tanda tangan).
  final String certificateNumber;
  final String verificationUrl;
  final String qrPayload;
  final String signatureUrl;
  final String principalName;

  const PplCertificateGate(
    this.requirements,
    this.certificateUrl, {
    this.delegationActive = false,
    this.delegatedToName = '',
    this.endorsedViaDelegation = false,
    this.endorsedByName = '',
    this.bypassStatus = '',
    this.bypassReason = '',
    this.certificateNumber = '',
    this.verificationUrl = '',
    this.qrPayload = '',
    this.signatureUrl = '',
    this.principalName = '',
  });

  bool get bypassPending => bypassStatus == 'pending';
  bool get bypassRejected => bypassStatus == 'rejected';

  /// Kalimat pengesahan yang tampil di sertifikat.
  String get endorsementLabel {
    if (endorsedViaDelegation) {
      final who = endorsedByName.isNotEmpty
          ? endorsedByName
          : (delegatedToName.isNotEmpty
              ? delegatedToName
              : 'penerima delegasi');
      return 'Disahkan atas delegasi Kepala Sekolah oleh $who';
    }
    return 'Disahkan oleh Kepala Sekolah';
  }

  bool get unlocked => requirements.every((r) => r.done);
  bool get mentorApproved =>
      requirements.firstWhere((r) => r.key == 'mentor').done;
  bool get principalApproved =>
      requirements.firstWhere((r) => r.key == 'principal').done;
  int get doneCount => requirements.where((r) => r.done).length;

  String get statusLabel {
    if (unlocked) return 'Sertifikat terbuka';
    if (!mentorApproved) return 'Menunggu persetujuan guru pamong';
    if (!principalApproved) {
      if (bypassPending) {
        return 'Bypass diajukan — menunggu keputusan kepala sekolah';
      }
      if (delegationActive) {
        return delegatedToName.isNotEmpty
            ? 'Delegasi aktif ke $delegatedToName — menunggu pengesahan'
            : 'Delegasi aktif — menunggu pengesahan atas delegasi';
      }
      return 'Menunggu pengesahan kepala sekolah';
    }
    return 'Syarat sertifikat belum lengkap';
  }

  /// [participant] item peserta dari dashboard, [certificate]
  /// respons modul sertifikat (boleh kosong). Keduanya digabung;
  /// field di [certificate] menang.
  factory PplCertificateGate.from(
    Map<String, dynamic>? participant, [
    Map<String, dynamic>? certificate,
    DateTime? now,
  ]) {
    final m = <String, dynamic>{
      ...?participant,
      ...?certificate,
    };
    bool truthy(String key) {
      final v = m[key];
      if (v == true) return true;
      final s = (v ?? '').toString().trim().toLowerCase();
      return s == 'true' || s == '1' || s == 'ya' || s == 'selesai';
    }

    bool present(List<String> keys) => keys.any((k) {
          final v = (m[k] ?? '').toString().trim();
          return v.isNotEmpty && v != 'null' && v != 'false';
        });

    num? number(List<String> keys) {
      for (final k in keys) {
        final v = m[k];
        if (v is num) return v;
        final parsed = num.tryParse((v ?? '').toString());
        if (parsed != null) return parsed;
      }
      return null;
    }

    final status = (m['certificate_status'] ?? m['status'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final endDate = DateTime.tryParse((m['end_date'] ?? '').toString());
    final today = now ?? DateTime.now();
    final periodDone = truthy('period_completed') ||
        truthy('is_period_completed') ||
        status == 'selesai' ||
        status == 'completed' ||
        (endDate != null &&
            !DateTime(endDate.year, endDate.month, endDate.day)
                .isAfter(DateTime(today.year, today.month, today.day)));

    final journalCount = number(['journal_count', 'journals_count']);
    final journalRequired = number(['journal_required', 'journals_required']);
    final journalsDone = truthy('journals_completed') ||
        truthy('journal_completed') ||
        (journalCount != null &&
            journalRequired != null &&
            journalRequired > 0 &&
            journalCount >= journalRequired);

    final reportDone = truthy('report_completed') ||
        truthy('reports_completed') ||
        present(['report_submitted_at', 'final_report_url']);

    final assessmentDone = truthy('assessment_completed') ||
        truthy('assessed') ||
        number(['final_score', 'assessment_score']) != null;

    final mentorDone = present(['mentor_approved_at']) ||
        truthy('mentor_approved') ||
        (m['mentor_approval_status'] ?? '').toString().toLowerCase() ==
            'approved' ||
        status == 'waiting_principal' ||
        status == 'approved' ||
        status == 'issued';

    String textOf(List<String> keys) {
      for (final k in keys) {
        final v = (m[k] ?? '').toString().trim();
        if (v.isNotEmpty && v != 'null') return v;
      }
      return '';
    }

    final delegatedToRaw = textOf([
      'principal_delegated_to_name',
      'certificate_delegated_to_name',
      'delegated_to_name',
      'principal_delegated_to',
      'certificate_delegated_to',
    ]);
    // ID angka bukan nama; jangan tampilkan sebagai nama orang.
    final delegatedToName =
        num.tryParse(delegatedToRaw) == null ? delegatedToRaw : '';
    final delegationActive = truthy('certificate_approval_delegated') ||
        truthy('principal_delegation_active') ||
        truthy('approval_delegated') ||
        present(['principal_delegated_to', 'certificate_delegated_to']) ||
        (m['delegation_status'] ?? '').toString().toLowerCase() == 'active';
    final endorsedByName = textOf([
      'endorsed_by_name',
      'principal_endorsed_by_name',
      'delegated_approved_by_name',
      'principal_approved_by_name',
    ]);
    final delegatedEndorsed = present([
          'delegated_approved_at',
          'delegated_endorsed_at',
          'certificate_delegated_approved_at',
        ]) ||
        (truthy('endorsed_via_delegation') &&
            present(['principal_approved_at', 'endorsed_at'])) ||
        truthy('delegated_approved');
    final endorsedViaDelegation = delegatedEndorsed ||
        truthy('endorsed_via_delegation') ||
        truthy('principal_approval_via_delegation');
    final bypassStatus =
        textOf(['certificate_bypass_status', 'bypass_status', 'bypass_state'])
            .toLowerCase();
    final bypassReason = textOf(['certificate_bypass_reason', 'bypass_reason']);

    // Pengajuan bypass (pending/approved) saja TIDAK mengesahkan:
    // tetap perlu pengesahan kepsek langsung ATAU pengesahan
    // oleh penerima delegasi.
    final principalDone = delegatedEndorsed ||
        present(['principal_approved_at']) ||
        truthy('principal_approved') ||
        (m['principal_approval_status'] ?? '').toString().toLowerCase() ==
            'approved' ||
        status == 'approved' ||
        status == 'issued';
    final principalHint = principalDone
        ? (endorsedViaDelegation
            ? 'Disahkan atas delegasi Kepala Sekolah'
                '${endorsedByName.isNotEmpty ? ' oleh $endorsedByName' : (delegatedToName.isNotEmpty ? ' oleh $delegatedToName' : '')}.'
            : 'Kepala sekolah sudah mengesahkan.')
        : bypassStatus == 'pending'
            ? 'Bypass diajukan guru pamong, menunggu keputusan '
                'kepala sekolah (tercatat + notifikasi).'
            : delegationActive
                ? 'Delegasi aktif'
                    '${delegatedToName.isNotEmpty ? ' ke $delegatedToName' : ''}'
                    ' — menunggu pengesahan atas delegasi.'
                : 'Kepala sekolah mengesahkan setelah pamong setuju, '
                    'atau mendelegasikan bila sibuk.';

    return PplCertificateGate(
      [
        PplCertificateRequirement(
          'period',
          'Masa PPL selesai',
          periodDone
              ? 'Masa praktik sudah berakhir.'
              : 'Selesaikan masa PPL sampai tanggal akhir.',
          periodDone,
        ),
        PplCertificateRequirement(
          'journals',
          'Jurnal mingguan lengkap',
          journalsDone
              ? 'Semua jurnal mingguan terisi.'
              : 'Lengkapi jurnal mingguan sampai minggu terakhir.',
          journalsDone,
        ),
        PplCertificateRequirement(
          'report',
          'Laporan akhir lengkap',
          reportDone
              ? 'Laporan akhir sudah terkumpul.'
              : 'Unggah laporan akhir + dokumentasi.',
          reportDone,
        ),
        PplCertificateRequirement(
          'assessment',
          'Penilaian guru pamong',
          assessmentDone
              ? 'Guru pamong sudah memberi nilai.'
              : 'Menunggu guru pamong memberi penilaian.',
          assessmentDone,
        ),
        PplCertificateRequirement(
          'mentor',
          'Persetujuan kelulusan guru pamong',
          mentorDone
              ? 'Guru pamong menyetujui kelulusan.'
              : 'Guru pamong harus menyetujui dulu.',
          mentorDone,
        ),
        PplCertificateRequirement(
          'principal',
          'Pengesahan kepala sekolah / delegasi resmi',
          principalHint,
          principalDone,
        ),
      ],
      (m['certificate_url'] ?? '').toString().trim(),
      delegationActive: delegationActive,
      delegatedToName: delegatedToName,
      endorsedViaDelegation: endorsedViaDelegation && principalDone,
      endorsedByName: endorsedByName,
      bypassStatus: bypassStatus,
      bypassReason: bypassReason,
      certificateNumber: textOf(['certificate_number', 'cert_number']),
      verificationUrl:
          textOf(['verification_url', 'certificate_verification_url']),
      qrPayload: textOf(['qr_payload', 'certificate_qr_payload']),
      signatureUrl: textOf(['signature_url', 'principal_signature_url']),
      principalName: textOf(['principal_name', 'headmaster_name']),
    );
  }
}
