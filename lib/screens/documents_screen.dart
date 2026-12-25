import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import '../widgets/digital_card_modal.dart';
import 'api_features_screen.dart' show fmtDateId;

/// Halaman Dokumen siswa — tersambung ke GET /student/documents
/// (API Sandi, terverifikasi hidup 2026-12-18) + Kartu Pelajar Digital.
class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _docs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _role => ApiClient.instance.currentRole;
  bool get _isStudent => _role == 'siswa';

  Future<void> _load() async {
    if (!_isStudent && _role != 'admin') {
      setState(() {
        _docs = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = _role == 'admin'
          ? await ApiClient.instance.getAdminDocuments()
          : await ApiClient.instance.getStudentDocuments();
      if (!mounted) return;
      setState(() {
        _docs = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _typeLabel(dynamic t) {
    switch ((t ?? '').toString()) {
      case 'report_card':
        return 'Rapor';
      case 'certificate':
        return 'Sertifikat';
      case 'letter':
        return 'Surat keterangan';
      case 'student_card':
        return 'Kartu pelajar';
      default:
        return 'Dokumen';
    }
  }

  String _sizeLabel(dynamic bytes) {
    final n = bytes is num ? bytes.toDouble() : double.tryParse('$bytes');
    if (n == null || n <= 0) return '';
    if (n < 1024) return '${n.round()} B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(0)} KB';
    return '${(n / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Color _typeColor(dynamic t) {
    switch ((t ?? '').toString()) {
      case 'report_card':
        return AppColors.emeraldMain;
      case 'certificate':
        return AppColors.goldDark;
      case 'letter':
        return const Color(0xFF2563EB);
      case 'student_card':
        return const Color(0xFF0F766E);
      default:
        return const Color(0xFF7C3AED);
    }
  }

  IconData _typeIcon(dynamic t) {
    switch ((t ?? '').toString()) {
      case 'report_card':
        return Icons.assignment_rounded;
      case 'certificate':
        return Icons.workspace_premium_rounded;
      case 'letter':
        return Icons.mail_rounded;
      case 'student_card':
        return Icons.badge_rounded;
      default:
        return Icons.description_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Dokumen'),
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: RefreshIndicator(
            onRefresh: _load,
            color: AppColors.emeraldDeep,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppResponsive.pagePadding(context, bottom: 24),
              children: [
                if (_isStudent) ...[
                  PremiumCard(
                    padding: EdgeInsets.zero,
                    radius: 20,
                    onTap: () => DigitalCardModal.show(context),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 64),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.emeraldDark,
                            AppColors.emeraldMain
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.goldLight.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Row(
                        children: [
                          PremiumSoftIcon(
                              icon: Icons.badge_rounded,
                              color: AppColors.goldLight,
                              size: 42),
                          SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kartu Pelajar Digital',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Buka & unduh PNG HD ukuran KTP/ATM',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                PremiumSectionTitle(
                  icon: Icons.folder_open_rounded,
                  title: _isStudent
                      ? 'Dokumen dari sekolah'
                      : _role == 'admin'
                          ? 'Dokumen siswa (admin)'
                          : 'Dokumen untuk peran Anda',
                  subtitle: _docs.isEmpty
                      ? 'Rapor, surat, dan sertifikat dari server sekolah.'
                      : '${_docs.length} dokumen • ketuk untuk membuka berkasnya.',
                ),
                const SizedBox(height: 10),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 28),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: AppColors.emeraldDeep)),
                  )
                else if (_error != null)
                  PremiumEmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Dokumen gagal dimuat',
                    message: _error,
                    color: AppColors.goldDark,
                    actionLabel: 'Muat Ulang',
                    actionIcon: Icons.refresh_rounded,
                    onAction: _load,
                  )
                else if (_docs.isEmpty)
                  PremiumEmptyState(
                    icon: Icons.folder_open_rounded,
                    title: 'Belum ada dokumen',
                    message: _isStudent
                        ? 'Belum ada dokumen dari server. '
                            'Bila sekolah sudah mengunggah dokumen untukmu '
                            '(rapor, surat keterangan, sertifikat), '
                            'dokumen itu akan tampil di sini.'
                        : _role == 'ppl'
                            ? 'Dokumen PPL (RPP & laporan) ada di menu '
                                'Peserta PPL, bukan di sini.'
                            : 'Belum ada dokumen dari server untuk '
                                'peran Anda. Kartu Pelajar khusus siswa; '
                                'guru memakai Kartu Guru di Beranda.',
                    color: AppColors.goldDark,
                  )
                else
                  for (final raw in _docs) ...[
                    Builder(builder: (_) {
                      final doc = raw is Map
                          ? Map<String, dynamic>.from(raw)
                          : <String, dynamic>{};
                      final url = ApiClient.resolveMediaUrl(
                          (doc['file_url'] ?? '').toString());
                      final size = _sizeLabel(doc['file_size_bytes']);
                      return PremiumCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 3),
                        radius: 20,
                        child: PremiumListRow(
                          icon: _typeIcon(doc['type']),
                          iconColor: _typeColor(doc['type']),
                          title: (doc['title'] ?? 'Dokumen').toString(),
                          subtitle: [
                            if (doc['issued_at'] != null)
                              fmtDateId(doc['issued_at']),
                            if (size.isNotEmpty) size,
                            if (url.isEmpty) 'berkas belum tersedia',
                          ].join(' \u2022 '),
                          badge: _typeLabel(doc['type']),
                          badgeColor: _typeColor(doc['type']),
                          trailing: Icon(
                              url.isEmpty
                                  ? Icons.file_present_outlined
                                  : Icons.open_in_new_rounded,
                              size: 18,
                              color: url.isEmpty
                                  ? context.premium.muted
                                  : AppColors.emeraldMain),
                          onTap: url.isEmpty
                              ? () =>
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Berkas dokumen belum tersedia dari server.')),
                                  )
                              : () => launchUrl(Uri.parse(url),
                                  mode: LaunchMode.externalApplication),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
