import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/text_clean.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_form.dart';

/// Kotak Saran: kirim saran ke sekolah (POST /suggestions,
/// API_REQUEST butir 20). Bila server belum siap, saran disimpan
/// sebagai draf di HP dan ditandai jujur "menunggu server" —
/// tidak pura-pura terkirim. Admin/kepala sekolah melihat daftar.
class SuggestionBoxScreen extends StatefulWidget {
  const SuggestionBoxScreen({super.key, this.seedSuggestions});

  /// Hanya untuk pratinjau/tes daftar admin/kepsek.
  final List<Map<String, dynamic>>? seedSuggestions;

  @override
  State<SuggestionBoxScreen> createState() => _SuggestionBoxScreenState();
}

class _SuggestionBoxScreenState extends State<SuggestionBoxScreen> {
  static const _categories = [
    'Pembelajaran',
    'Fasilitas',
    'Kegiatan',
    'Pelayanan',
    'Lainnya',
  ];
  static const _draftKey = 'suggestion_draft';

  final _ctrl = TextEditingController();
  String _category = _categories.first;
  bool _anonymous = false;
  bool _sending = false;
  bool _hasDraft = false;
  String? _notice;
  bool _listLoading = false;
  Timer? _draftTimer;
  String? _listError;
  List<dynamic> _suggestions = [];

  bool get _canViewList =>
      widget.seedSuggestions != null || ApiClient.instance.isAdminOrPrincipal;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
    if (widget.seedSuggestions != null) {
      _suggestions = widget.seedSuggestions!;
    } else if (_canViewList) {
      _loadList();
    }
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  bool _truthy(dynamic v) {
    if (v == true) return true;
    if (v is num) return v != 0;
    final t = (v ?? '').toString().trim().toLowerCase();
    return t == 'true' || t == '1' || t == 'ya';
  }

  /// Draf tersimpan saat mengetik (debounce), bukan hanya saat
  /// kirim gagal — aplikasi tertutup pun draf tidak hilang.
  void _queueDraftSave() {
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 600), () {
      if (_ctrl.text.trim().isEmpty) {
        OfflineCache.remove(_draftKey);
        if (mounted) setState(() => _hasDraft = false);
      } else {
        _saveDraft();
      }
    });
  }

  Future<void> _restoreDraft() async {
    final draft = await OfflineCache.loadMap(_draftKey);
    if (!mounted || draft.isEmpty) return;
    setState(() {
      _category = _categories.contains(draft['category'])
          ? draft['category'].toString()
          : _categories.first;
      _ctrl.text = (draft['body'] ?? '').toString();
      _anonymous = _truthy(draft['is_anonymous']);
      _hasDraft = _ctrl.text.trim().isNotEmpty;
      if (_hasDraft) {
        _notice = 'Draf saran tersimpan di HP, menunggu server. '
            'Tekan Kirim Saran untuk mencoba lagi.';
      }
    });
  }

  Future<void> _saveDraft() async {
    await OfflineCache.save(_draftKey, {
      'category': _category,
      'body': _ctrl.text.trim(),
      'is_anonymous': _anonymous,
    });
    if (mounted) {
      setState(() => _hasDraft = _ctrl.text.trim().isNotEmpty);
    }
  }

  Future<void> _deleteDraft() async {
    await OfflineCache.remove(_draftKey);
    if (!mounted) return;
    setState(() {
      _hasDraft = false;
      _notice = null;
      _ctrl.clear();
    });
  }

  Future<void> _send() async {
    final body = _ctrl.text.trim();
    if (body.length < 10) {
      setState(
          () => _notice = 'Isi saran minimal 10 huruf agar jelas maksudnya.');
      return;
    }
    setState(() {
      _sending = true;
      _notice = null;
    });
    try {
      await ApiClient.instance.createSuggestion(
        category: _category,
        body: body,
        isAnonymous: _anonymous,
      );
      await OfflineCache.remove(_draftKey);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _hasDraft = false;
        _ctrl.clear();
        _notice = 'Terima kasih, saranmu sudah terkirim ke sekolah.';
      });
      if (_canViewList && widget.seedSuggestions == null) _loadList();
    } on ApiException catch (e) {
      await _saveDraft();
      if (!mounted) return;
      setState(() {
        _sending = false;
        // Bedakan: server menolak dengan pesan (tampilkan apa
        // adanya) vs server/endpoint belum siap / offline
        // (draf menunggu). Jangan semua dibilang "menunggu".
        _notice = (e.statusCode == 0 || e.statusCode == 404)
            ? 'Belum terkirim: server Kotak Saran belum terjangkau. '
                'Saranmu tersimpan sebagai draf di HP ini (menunggu '
                'server), coba kirim lagi nanti.'
            : 'Server menolak saran: ${e.message} '
                'Draf tetap tersimpan di HP, perbaiki lalu kirim lagi.';
      });
    } catch (_) {
      await _saveDraft();
      if (!mounted) return;
      setState(() {
        _sending = false;
        _notice = 'Belum terkirim: koneksi bermasalah. Saranmu '
            'tersimpan sebagai draf di HP ini (menunggu server), '
            'coba kirim lagi nanti.';
      });
    }
  }

  Future<void> _loadList() async {
    setState(() {
      _listLoading = true;
      _listError = null;
    });
    try {
      final data = await ApiClient.instance.getSuggestions();
      if (!mounted) return;
      setState(() {
        _suggestions = data;
        _listLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _listLoading = false;
        _listError = 'Daftar saran belum bisa dimuat: server Kotak Saran '
            'masih disiapkan (API_REQUEST butir 20).';
      });
    }
  }

  String _fmt(String raw) {
    final d = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (d == null) return raw;
    return DateFormat('d MMM yyyy • HH.mm', 'id_ID').format(d.toLocal());
  }

  Widget _suggestionCard(Map m) {
    final anon = _truthy(m['is_anonymous']) || _truthy(m['anonymous']);
    final name =
        anon ? 'Anonim' : cleanField(m, ['sender_name', 'name'], 'Pengirim');
    final status = cleanField(m, ['status'], 'baru');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 12.5)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Text(status,
                  style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.goldDark)),
            ),
          ]),
          const SizedBox(height: 3),
          Text(
            [
              cleanField(m, ['category', 'kategori'], 'Lainnya'),
              if ((m['created_at'] ?? '').toString().isNotEmpty)
                _fmt(m['created_at'].toString()),
            ].join(' • '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.emeraldMain),
          ),
          const SizedBox(height: 5),
          Text(
              stripHtml(m['body']).isNotEmpty
                  ? stripHtml(m['body'])
                  : stripHtml(m['isi']),
              style: const TextStyle(fontSize: 12, height: 1.45)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Kotak Saran'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PremiumFormHeader(
                        icon: Icons.markunread_mailbox_rounded,
                        title: 'Sampaikan Saranmu',
                        subtitle:
                            'Untuk pembelajaran, fasilitas, kegiatan, atau pelayanan sekolah.',
                      ),
                      const SizedBox(height: 12),
                      const Text('Kategori',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final c in _categories)
                          ChoiceChip(
                            label:
                                Text(c, style: const TextStyle(fontSize: 11)),
                            selected: _category == c,
                            onSelected: (_) {
                              setState(() => _category = c);
                              _queueDraftSave();
                            },
                            selectedColor: AppColors.emeraldDeep,
                            labelStyle: TextStyle(
                                color: _category == c
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w800),
                            visualDensity: VisualDensity.compact,
                          ),
                      ]),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _ctrl,
                        onChanged: (_) => _queueDraftSave(),
                        minLines: 4,
                        maxLines: 7,
                        maxLength: 1000,
                        decoration: premiumFieldDecoration(
                          label: 'Isi saran',
                          hint: 'Tulis saranmu dengan sopan dan jelas…',
                          icon: Icons.edit_note_rounded,
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: _anonymous,
                        onChanged: (v) {
                          setState(() => _anonymous = v);
                          _queueDraftSave();
                        },
                        activeColor: AppColors.emeraldDeep,
                        title: const Text('Kirim sebagai anonim',
                            style: TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w800)),
                        subtitle: const Text(
                            'Namamu tidak ditampilkan ke penerima saran.',
                            style: TextStyle(fontSize: 11)),
                      ),
                      if (_notice != null) ...[
                        OfflineBanner(label: _notice),
                      ],
                      Row(children: [
                        if (_hasDraft) ...[
                          PremiumCancelButton(
                              label: 'Hapus draf', onPressed: _deleteDraft),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: PremiumPrimaryButton(
                            label: 'Kirim Saran',
                            icon: Icons.send_rounded,
                            loading: _sending,
                            onPressed: _sending ? null : _send,
                          ),
                        ),
                      ]),
                    ]),
              ),
            ),
            if (_canViewList) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Expanded(
                  child: Text('Saran Masuk',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                ),
                if (widget.seedSuggestions == null)
                  IconButton(
                    onPressed: _listLoading ? null : _loadList,
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    tooltip: 'Muat ulang daftar saran',
                  ),
              ]),
              const SizedBox(height: 6),
              if (_listLoading)
                const Center(
                    child: Padding(
                  padding: EdgeInsets.all(18),
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep),
                ))
              else if (_listError != null)
                OfflineBanner(label: _listError, onRetry: _loadList)
              else if (_suggestions.isEmpty)
                const PremiumEmptyState(
                    icon: Icons.mark_email_unread_rounded,
                    title: 'Belum ada saran masuk',
                    message:
                        'Saran dari siswa, guru, dan orang tua tampil di sini.')
              else
                for (final m in _suggestions.whereType<Map>()) ...[
                  _suggestionCard(m),
                  const SizedBox(height: 6),
                ],
            ],
          ],
        ),
      ),
    );
  }
}
