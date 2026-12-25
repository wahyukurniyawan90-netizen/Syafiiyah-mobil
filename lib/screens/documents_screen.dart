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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Dokumen'),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 24),
            children: [
              if (_isStudent) ...[
              InkWell(
                onTap: () => DigitalCardModal.show(context),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.emeraldDark, AppColors.emeraldMain],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.goldLight.withValues(alpha: 0.6),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.badge_rounded,
                          color: AppColors.goldLight, size: 26),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kartu Pelajar Digital',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Buka & unduh PNG HD ukuran KTP/ATM',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ],
              Row(
                children: [
                  const Icon(Icons.folder_open_rounded,
                      color: AppColors.emeraldMain, size: 18),
                  const SizedBox(width: 7),
                  Text(
                    _isStudent
                        ? 'Dokumen dari sekolah'
                        : _role == 'admin'
                            ? 'Dokumen siswa (admin)'
                            : 'Dokumen untuk peran Anda',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 28),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.emeraldDeep)),
                )
              else if (_error != null)
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      ElevatedButton(
                          onPressed: _load, child: const Text('Muat Ulang')),
                    ],
                  ),
                )
              else if (_docs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Text(
                    _isStudent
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
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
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
                    return InkWell(
                      onTap: url.isEmpty
                          ? () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Berkas dokumen belum tersedia dari server.')),
                              )
                          : () => launchUrl(Uri.parse(url),
                              mode: LaunchMode.externalApplication),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.description_rounded,
                                  color: AppColors.goldDark, size: 21),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (doc['title'] ?? 'Dokumen').toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_typeLabel(doc['type'])}'
                                    '${doc['issued_at'] != null ? ' • ${fmtDateId(doc['issued_at'])}' : ''}'
                                    '${size.isNotEmpty ? ' • $size' : ''}'
                                    '${url.isEmpty ? ' • berkas belum tersedia' : ''}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                                url.isEmpty
                                    ? Icons.file_present_outlined
                                    : Icons.open_in_new_rounded,
                                size: 18,
                                color: url.isEmpty
                                    ? AppColors.textSecondary
                                    : AppColors.emeraldMain),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
