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
  const _Contact(this.name, this.role, this.phone,
      {this.whatsapp = '', this.photo = '', this.sortOrder = 0});
  final String name;
  final String role;

  /// Nomor telepon (tombol Telepon). Terpisah dari WhatsApp.
  final String phone;

  /// Nomor WhatsApp (tombol WhatsApp; kosong = pakai [phone]).
  final String whatsapp;
  final String photo;
  final int sortOrder;

  String get waNumber => whatsapp.isNotEmpty ? whatsapp : phone;
  bool get hasAnyNumber => phone.isNotEmpty || whatsapp.isNotEmpty;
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
  String _filter = 'Semua'; // Semua / Ada Nomor / Belum Ada Nomor
  final _searchCtrl = TextEditingController();
  List<_Contact> _contacts = [];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static const _placeholders = [
    _Contact('Tata Usaha / Admin Sekolah', 'Administrasi sekolah', ''),
    _Contact('Kepala Sekolah', 'Pimpinan sekolah', ''),
    _Contact('Wali Kelas', 'Pendamping kelas', ''),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.seedContacts != null) {
      _contacts = _sorted(
          widget.seedContacts!.map(_fromMap).whereType<_Contact>().toList());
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

  bool _truthy(dynamic v) {
    if (v == true) return true;
    if (v is num) return v != 0;
    final s = (v ?? '').toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'ya' || s == 'aktif';
  }

  List<_Contact> _sorted(List<_Contact> list) => list
    ..sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) return byOrder;
      final byNumber =
          (b.hasAnyNumber ? 1 : 0).compareTo(a.hasAnyNumber ? 1 : 0);
      if (byNumber != 0) return byNumber;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  _Contact? _fromMap(Map m) {
    // Kontak nonaktif tidak ditampilkan.
    if (m.containsKey('is_active') && !_truthy(m['is_active'])) return null;
    if (m.containsKey('active') && !_truthy(m['active'])) return null;
    final name = _s(m, ['name', 'nama', 'title', 'teacher_name', 'nama_guru']);
    if (name.isEmpty) return null;
    return _Contact(
      name,
      _s(m, ['role_label', 'school_role', 'role', 'jabatan', 'subject_name']),
      // Telepon dan WA terpisah. parent_phone TIDAK dipakai:
      // itu nomor orang tua siswa, bukan kontak sekolah.
      _s(m, ['phone', 'telephone', 'telp', 'no_telp', 'no_hp', 'hp']),
      whatsapp: _s(m, ['whatsapp', 'wa', 'wa_number', 'whatsapp_number']),
      photo: PersonAvatar.photoOf(
          m is Map<String, dynamic> ? m : Map<String, dynamic>.from(m)),
      sortOrder: m['sort_order'] is num
          ? (m['sort_order'] as num).toInt()
          : int.tryParse('${m['sort_order'] ?? ''}') ?? 0,
    );
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = ApiClient.instance;
    final found = <_Contact>[];
    var anyFail = false;

    // Tiga sumber dimuat BERSAMA, urutan gabung tetap 1-2-3
    // (audit kecepatan 2026-12-20).
    Future<List<_Contact>> sourceSchool() async {
      // 1) Kontak sekolah resmi (butir 21) + cache offline.
      try {
        final data = await api.getSchoolContacts();
        await OfflineCache.save('school_contacts', data);
        _serverReady = true;
        return data
            .whereType<Map>()
            .map(_fromMap)
            .whereType<_Contact>()
            .toList();
      } catch (_) {
        anyFail = true;
        final cached = await OfflineCache.loadList('school_contacts');
        return cached
            .whereType<Map>()
            .map(_fromMap)
            .whereType<_Contact>()
            .toList();
      }
    }

    Future<List<_Contact>> sourceAdmin() async {
      // 2) Data yang sudah ada: admin melihat daftar guru/admin.
      if (api.currentRole != 'admin') return const [];
      try {
        final users = await api.getAdminUsers(perPage: 200);
        final out = <_Contact>[];
        for (final u in users.whereType<Map>()) {
          final role = _s(u, ['school_role', 'role']);
          if (role == 'siswa' || role == 'orang_tua') continue;
          final c = _fromMap(u);
          if (c != null && c.hasAnyNumber) out.add(c);
        }
        return out;
      } catch (_) {
        anyFail = true;
        return const [];
      }
    }

    Future<List<_Contact>> sourceHomeroom() async {
      // 3) Wali kelas dari data kelas wali bila akun ini wali kelas.
      if (!api.canEditParentContact || api.currentRole == 'admin') {
        return const [];
      }
      try {
        final cls = await api.getHomeroomClass();
        final out = <_Contact>[];
        for (final key in ['homeroom_teacher', 'wali_kelas', 'teacher']) {
          if (cls[key] is Map) {
            final c = _fromMap(Map<String, dynamic>.from(cls[key] as Map));
            if (c != null) {
              out.add(_Contact(
                  c.name, c.role.isEmpty ? 'Wali Kelas' : c.role, c.phone,
                  whatsapp: c.whatsapp, photo: c.photo));
            }
          }
        }
        final name = _s(cls, ['homeroom_teacher_name', 'wali_kelas_nama']);
        if (name.isNotEmpty) {
          out.add(_Contact(name, 'Wali Kelas',
              _s(cls, ['homeroom_teacher_phone', 'wali_kelas_phone'])));
        }
        return out;
      } catch (_) {
        anyFail = true;
        return const [];
      }
    }

    final parts = await Future.wait<List<_Contact>>(
        [sourceSchool(), sourceAdmin(), sourceHomeroom()]);
    for (final part in parts) {
      found.addAll(part);
    }

    // Dedupe nama+nomor; urutan server (sort_order) dihormati.
    final seen = <String>{};
    final deduped = <_Contact>[];
    for (final c in _sorted(found)) {
      if (seen.add('${c.name.toLowerCase()}|${c.phone}|${c.whatsapp}')) {
        deduped.add(c);
      }
    }
    // Penanda jujur untuk peran penting yang belum ada datanya.
    for (final p in _placeholders) {
      final exists = deduped.any((c) =>
          c.role
              .toLowerCase()
              .contains(p.name.split(' ').first.toLowerCase()) ||
          c.name.toLowerCase().contains(p.name.split(' ').first.toLowerCase()));
      if (!exists) deduped.add(p);
    }

    final saved =
        anyFail ? await OfflineCache.savedAt('school_contacts') : null;
    if (!mounted) return;
    setState(() {
      _contacts = deduped;
      _offline = anyFail && deduped.any((c) => c.hasAnyNumber);
      _savedAt = saved;
      _loading = false;
    });
  }

  Future<void> _open(Uri uri, String fail) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(fail)));
    }
  }

  /// URI telepon: seluler + telepon rumah/kantor (0334-...) sama
  /// bisa ditelepon; WA tetap hanya nomor seluler valid.
  Uri? _telUri(String raw) {
    final trimmed = raw.trim();
    var digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 9 || digits.length > 15) return null;
    if (trimmed.startsWith('+')) {
      // sudah internasional
    } else if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (digits.startsWith('8')) {
      digits = '62$digits';
    }
    return Uri.parse('tel:+$digits');
  }

  Widget _action(
      IconData icon, String label, Color color, VoidCallback? onTap) {
    final pal = context.premium;
    return Expanded(
      child: SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 16),
          label: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            foregroundColor:
                pal.dark ? Color.lerp(color, Colors.white, 0.35) : color,
            backgroundColor: color.withValues(alpha: pal.dark ? 0.20 : 0.08),
            side: BorderSide(color: color.withValues(alpha: 0.55)),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }

  Widget _card(_Contact c) {
    final wa = PhoneNumber.waLink(c.waNumber);
    final tel = _telUri(c.phone);
    final hasPhone = c.hasAnyNumber;
    final waInvalid = c.waNumber.isNotEmpty && wa == null;
    final telInvalid = c.phone.isNotEmpty && tel == null;
    final pal = context.premium;
    return PremiumCard(
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PremiumListRow(
          leading: PersonAvatar(
            name: c.name,
            photo: c.photo,
            size: 42,
            fallbackIcon: Icons.contact_phone_rounded,
          ),
          title: c.name,
          subtitle: [
            if (c.role.isNotEmpty) c.role,
            hasPhone
                ? PhoneNumber.format(c.phone.isNotEmpty ? c.phone : c.whatsapp)
                : 'Nomor belum diisi server',
          ].join(' • '),
          badge: hasPhone ? 'Ada nomor' : 'Belum ada',
          badgeColor: hasPhone ? AppColors.emeraldMain : AppColors.goldDark,
        ),
        if (waInvalid || telInvalid) ...[
          const SizedBox(height: 6),
          Row(children: [
            const PremiumSoftIcon(
                icon: Icons.warning_amber_rounded,
                color: AppColors.goldDark,
                size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                [
                  if (waInvalid)
                    'Nomor WhatsApp tidak valid, tombol WhatsApp mati.',
                  if (telInvalid)
                    'Nomor telepon tidak valid, tombol Telepon mati.',
                ].join(' '),
                style:
                    TextStyle(fontSize: 10.8, height: 1.35, color: pal.muted),
              ),
            ),
          ]),
        ],
        if (hasPhone) ...[
          const SizedBox(height: 8),
          Row(children: [
            _action(
                Icons.chat_rounded,
                'WhatsApp',
                AppColors.emeraldMain,
                wa == null
                    ? null
                    : () =>
                        _open(Uri.parse(wa), 'WhatsApp tidak bisa dibuka.')),
            const SizedBox(width: 6),
            _action(
                Icons.call_rounded,
                'Telepon',
                const Color(0xFF0F766E),
                tel == null
                    ? null
                    : () => _open(tel, 'Telepon tidak bisa dibuka.')),
            const SizedBox(width: 6),
            _action(Icons.copy_rounded, 'Salin', AppColors.goldDark, () async {
              await Clipboard.setData(ClipboardData(
                  text: PhoneNumber.format(
                      c.phone.isNotEmpty ? c.phone : c.whatsapp)));
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nomor kontak disalin.')));
              }
            }),
          ]),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final items = _contacts.where((c) {
      final cocokCari = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.role.toLowerCase().contains(q);
      final cocokFilter = _filter == 'Semua' ||
          (_filter == 'Ada Nomor' ? c.hasAnyNumber : !c.hasAnyNumber);
      return cocokCari && cocokFilter;
    }).toList();
    final adaNomor = _contacts.where((c) => c.hasAnyNumber).length;
    return Scaffold(
      appBar: premiumAppBar(
        title: 'Kontak Penting',
        actions: [
          IconButton(
            onPressed: widget.seedContacts == null ? _load : null,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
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
                    PremiumSectionTitle(
                      icon: Icons.contact_phone_rounded,
                      title: 'Kontak Sekolah',
                      subtitle: _contacts.isEmpty
                          ? 'Nomor resmi sekolah untuk dihubungi'
                          : '${_contacts.length} kontak • $adaNomor ada nomornya',
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: premiumFieldDecoration(
                        label: 'Cari kontak',
                        hint: 'Ketik nama atau jabatan…',
                        icon: Icons.search_rounded,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 7, runSpacing: 7, children: [
                      for (final f in const [
                        'Semua',
                        'Ada Nomor',
                        'Belum Ada Nomor'
                      ])
                        PremiumFilterChip(
                          label: f,
                          icon: f == 'Semua'
                              ? Icons.contacts_rounded
                              : f == 'Ada Nomor'
                                  ? Icons.phone_in_talk_rounded
                                  : Icons.phone_disabled_rounded,
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        ),
                    ]),
                    const SizedBox(height: 10),
                    if (items.isEmpty)
                      PremiumEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Kontak tidak ditemukan',
                        message: _query.isNotEmpty
                            ? 'Tidak ada kontak untuk "$_query". Coba kata lain atau tampilkan semua.'
                            : 'Tidak ada kontak pada saringan ini.',
                        actionLabel: 'Tampilkan Semua',
                        actionIcon: Icons.contacts_rounded,
                        onAction: () => setState(() {
                          _query = '';
                          _searchCtrl.clear();
                          _filter = 'Semua';
                        }),
                      )
                    else
                      for (final c in items) ...[
                        _card(c),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
        ),
      ),
    );
  }
}
