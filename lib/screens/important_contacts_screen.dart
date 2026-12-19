import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/phone_number.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_form.dart';

class _Contact {
  const _Contact(this.name, this.role, this.phone);
  final String name;
  final String role;
  final String phone;
}

/// Kontak Penting: dari data yang sudah ada (kontak sekolah API
/// butir 21 bila siap, daftar guru/admin untuk admin, wali kelas
/// dari data kelas wali) + penanda jujur bila nomor belum diisi
/// server. Tidak mengarang nomor.
class ImportantContactsScreen extends StatefulWidget {
  const ImportantContactsScreen({super.key, this.seedContacts});

  /// Hanya untuk pratinjau/tes.
  final List<Map<String, dynamic>>? seedContacts;

  @override
  State<ImportantContactsScreen> createState() =>
      _ImportantContactsScreenState();
}

class _ImportantContactsScreenState extends State<ImportantContactsScreen> {
  bool _loading = true;
  bool _offline = false;
  DateTime? _savedAt;
  bool _serverReady = false;
  String _query = '';
  List<_Contact> _contacts = [];

  static const _placeholders = [
    _Contact('Tata Usaha / Admin Sekolah', 'Administrasi sekolah', ''),
    _Contact('Kepala Sekolah', 'Pimpinan sekolah', ''),
    _Contact('Wali Kelas', 'Pendamping kelas', ''),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.seedContacts != null) {
      _contacts = widget.seedContacts!.map(_fromMap).whereType<_Contact>().toList();
      _serverReady = true;
      _loading = false;
    } else {
      _load();
    }
  }

  String _s(Map m, List<String> keys) {
    for (final k in keys) {
      final v = (m[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }

  _Contact? _fromMap(Map m) {
    final name = _s(m, ['name', 'nama', 'title', 'teacher_name', 'nama_guru']);
    if (name.isEmpty) return null;
    return _Contact(
      name,
      _s(m, ['role_label', 'school_role', 'role', 'jabatan', 'subject_name']),
      _s(m, ['whatsapp', 'phone', 'no_hp', 'parent_phone']),
    );
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = ApiClient.instance;
    final found = <_Contact>[];
    var anyFail = false;

    // 1) Kontak sekolah resmi (butir 21) + cache offline.
    try {
      final data = await api.getSchoolContacts();
      await OfflineCache.save('school_contacts', data);
      _serverReady = true;
      found.addAll(data.whereType<Map>().map(_fromMap).whereType<_Contact>());
    } catch (_) {
      anyFail = true;
      final cached = await OfflineCache.loadList('school_contacts');
      found.addAll(cached.whereType<Map>().map(_fromMap).whereType<_Contact>());
    }

    // 2) Data yang sudah ada: admin melihat daftar guru/admin.
    if (api.currentRole == 'admin') {
      try {
        final users = await api.getAdminUsers(perPage: 200);
        for (final u in users.whereType<Map>()) {
          final role = _s(u, ['school_role', 'role']);
          if (role == 'siswa' || role == 'orang_tua') continue;
          final c = _fromMap(u);
          if (c != null && c.phone.isNotEmpty) found.add(c);
        }
      } catch (_) {
        anyFail = true;
      }
    }

    // 3) Wali kelas dari data kelas wali bila akun ini wali kelas.
    if (api.canEditParentContact && api.currentRole != 'admin') {
      try {
        final cls = await api.getHomeroomClass();
        for (final key in ['homeroom_teacher', 'wali_kelas', 'teacher']) {
          if (cls[key] is Map) {
            final c = _fromMap(Map<String, dynamic>.from(cls[key] as Map));
            if (c != null) {
              found.add(_Contact(c.name,
                  c.role.isEmpty ? 'Wali Kelas' : c.role, c.phone));
            }
          }
        }
        final name = _s(cls, ['homeroom_teacher_name', 'wali_kelas_nama']);
        if (name.isNotEmpty) {
          found.add(_Contact(name, 'Wali Kelas',
              _s(cls, ['homeroom_teacher_phone', 'wali_kelas_phone'])));
        }
      } catch (_) {
        anyFail = true;
      }
    }

    // Dedupe by name+phone, yang bernomor didahulukan.
    final seen = <String>{};
    final deduped = <_Contact>[];
    found.sort((a, b) => (b.phone.isNotEmpty ? 1 : 0)
        .compareTo(a.phone.isNotEmpty ? 1 : 0));
    for (final c in found) {
      if (seen.add('${c.name.toLowerCase()}|${c.phone}')) deduped.add(c);
    }
    // Penanda jujur untuk peran penting yang belum ada datanya.
    for (final p in _placeholders) {
      final exists = deduped.any((c) =>
          c.role.toLowerCase().contains(p.name.split(' ').first.toLowerCase()) ||
          c.name.toLowerCase().contains(p.name.split(' ').first.toLowerCase()));
      if (!exists) deduped.add(p);
    }

    final saved = anyFail
        ? await OfflineCache.savedAt('school_contacts')
        : null;
    if (!mounted) return;
    setState(() {
      _contacts = deduped;
      _offline = anyFail && deduped.any((c) => c.phone.isNotEmpty);
      _savedAt = saved;
      _loading = false;
    });
  }

  Future<void> _open(Uri uri, String fail) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(fail)));
    }
  }

  Widget _action(IconData icon, String label, VoidCallback? onTap) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          foregroundColor: AppColors.emeraldDeep,
          side: const BorderSide(color: AppColors.goldLight),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
    );
  }

  Widget _card(_Contact c) {
    final wa = PhoneNumber.waLink(c.phone);
    final tel = PhoneNumber.normalize(c.phone);
    final hasPhone = c.phone.trim().isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: const Icon(Icons.contact_phone_rounded,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 12.5)),
                    Text(
                      [
                        if (c.role.isNotEmpty) c.role,
                        hasPhone
                            ? PhoneNumber.format(c.phone)
                            : 'Nomor belum diisi server',
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10.5, color: AppColors.textSecondary),
                    ),
                  ]),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            _action(Icons.chat_rounded, 'WhatsApp',
                wa == null ? null : () => _open(Uri.parse(wa), 'WhatsApp tidak bisa dibuka.')),
            const SizedBox(width: 6),
            _action(Icons.call_rounded, 'Telepon',
                tel == null ? null : () => _open(Uri.parse('tel:+$tel'), 'Telepon tidak bisa dibuka.')),
            const SizedBox(width: 6),
            _action(
                Icons.copy_rounded,
                'Salin',
                hasPhone
                    ? () async {
                        await Clipboard.setData(
                            ClipboardData(text: PhoneNumber.format(c.phone)));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Nomor kontak disalin.')));
                        }
                      }
                    : null),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final items = _contacts
        .where((c) =>
            q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.role.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kontak Penting',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            onPressed: widget.seedContacts == null ? _load : null,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: ResponsiveContent(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.emeraldDeep))
            : ListView(
                padding: AppResponsive.pagePadding(context, bottom: 24),
                children: [
                  if (_offline)
                    OfflineBanner(savedAt: _savedAt, onRetry: _load),
                  if (!_serverReady && widget.seedContacts == null)
                    const OfflineBanner(
                      label: 'Daftar kontak resmi sekolah masih disiapkan '
                          'server (API_REQUEST butir 21). Yang tampil adalah '
                          'data yang sudah ada; nomor kosong berarti belum '
                          'diisi, bukan error.',
                    ),
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: premiumFieldDecoration(
                      label: 'Cari kontak',
                      hint: 'Ketik nama atau jabatan…',
                      icon: Icons.search_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (items.isEmpty)
                    const Text('Kontak tidak ditemukan.',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.textSecondary))
                  else
                    for (final c in items) ...[
                      _card(c),
                      const SizedBox(height: 6),
                    ],
                ],
              ),
      ),
    );
  }
}
