import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import 'modul_ajar_screen.dart';
import 'teacher_work_screen.dart';

/// Pantauan Arah Mengajar (ide Sandi 2026-12-23).
/// Modul Ajar = rencana bab, Jurnal = bukti terakhir sampai bab
/// berapa. Guru ingat pembahasan terakhir, ada tugas atau tidak,
/// dan bisa memantau kinerjanya sendiri per mapel-kelas.
class TeachingProgressScreen extends StatefulWidget {
  const TeachingProgressScreen({super.key, this.seedData});

  /// Data contoh untuk tes/screenshot (berlabel di layar).
  final Map<String, dynamic>? seedData;

  @override
  State<TeachingProgressScreen> createState() => _TeachingProgressScreenState();
}

class _TeachingProgressScreenState extends State<TeachingProgressScreen> {
  bool _loading = true;
  String? _error;
  bool _menungguServer = false;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data =
          widget.seedData ?? await ApiClient.instance.getTeachingProgress();
      if (!mounted) return;
      setState(() {
        _summary = data['summary'] is Map
            ? Map<String, dynamic>.from(data['summary'] as Map)
            : {};
        _items = _list(data['items']);
        _menungguServer = false;
        _loading = false;
      });
    } catch (_) {
      // Jalur server belum ter-deploy: tampilkan rencana dari
      // Modul Ajar yang sudah live, jurnal jujur menunggu server.
      try {
        final modul = await ApiClient.instance.getModulAjar();
        if (!mounted) return;
        final modules = _list(modul['modules']);
        final items = <Map<String, dynamic>>[];
        for (final a in _list(modul['assignments'])) {
          final mine = modules
              .where((m) =>
                  _int(m['id_mapel']) == _int(a['id_mapel']) &&
                  _int(m['id_kelas']) == _int(a['id_kelas']))
              .toList();
          items.add({
            'subject_name': a['nama_mapel'],
            'subject_code': a['kode_mapel'],
            'class_name': a['nama_kelas'],
            'planned': mine
                .map((m) => {
                      'title': m['title'],
                      'meeting_count': m['meeting_count'],
                      'status': m['status'],
                    })
                .toList(),
            'planned_meetings':
                mine.fold<int>(0, (s, m) => s + _int(m['meeting_count'])),
            'journal_count': null,
            'last_journal': null,
          });
        }
        setState(() {
          _items = items;
          _summary = {
            'modules_total': modules.length,
            'modules_published':
                modules.where((m) => m['status'] == 'published').length,
          };
          _menungguServer = true;
          _loading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _error = 'Data pantauan belum bisa dimuat. Coba lagi nanti.';
          _loading = false;
        });
      }
    }
  }

  Map<String, dynamic>? get _terakhir {
    Map<String, dynamic>? best;
    for (final item in _items) {
      final j = item['last_journal'];
      if (j is! Map) continue;
      final cur = Map<String, dynamic>.from(j);
      cur['subject_name'] = item['subject_name'];
      cur['class_name'] = item['class_name'];
      if (best == null || '${cur['date']}'.compareTo('${best['date']}') > 0) {
        best = cur;
      }
    }
    return best;
  }

  String _tanggal(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}');
    if (d == null) return '${v ?? '-'}';
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F0),
      appBar: AppBar(
        elevation: 0,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.emeraldDark, AppColors.emeraldMain]),
            border: Border(
                bottom: BorderSide(color: AppColors.goldMain, width: 1.4)),
          ),
        ),
        title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Pantauan Arah Mengajar',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text('Rencana bab • bukti jurnal • tugas',
                  style: TextStyle(fontSize: 10.5, color: Colors.white70)),
            ]),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFEAF5EE), Color(0xFFFFFBEB)]),
        ),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _kosong(Icons.cloud_off_rounded, _error!)
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(13, 9, 13, 20),
                      children: [
                        if (widget.seedData != null) _labelContoh(),
                        _ringkasan(),
                        if (_menungguServer) _bannerMenunggu(),
                        const SizedBox(height: 8),
                        _terakhirCard(),
                        const SizedBox(height: 10),
                        _judulBagian('Per Mapel • Kelas',
                            'Rencana dari Modul Ajar, bukti dari Jurnal.'),
                        const SizedBox(height: 8),
                        if (_items.isEmpty)
                          _kosong(
                              Icons.route_rounded,
                              'Belum ada mapel-kelas yang diampu terbaca. '
                              'Isi Modul Ajar dan Jurnal, arah mengajar '
                              'akan tampil di sini.')
                        else
                          ..._items.map(_itemCard),
                        const SizedBox(height: 4),
                        Row(children: [
                          Expanded(child: _tombol(false)),
                          const SizedBox(width: 8),
                          Expanded(child: _tombol(true)),
                        ]),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _tombol(bool utama) => SizedBox(
        height: 44,
        child: utama
            ? FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emeraldDeep,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.goldMain))),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const TeacherWorkScreen())),
                icon: const Icon(Icons.edit_note_rounded, size: 17),
                label: const Text('Isi Jurnal',
                    style: TextStyle(fontWeight: FontWeight.w700)))
            : OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white70,
                    foregroundColor: AppColors.emeraldDeep,
                    side: const BorderSide(color: AppColors.goldMain),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ModulAjarScreen())),
                icon: const Icon(Icons.auto_stories_rounded, size: 17),
                label: const Text('Modul Ajar',
                    style: TextStyle(fontWeight: FontWeight.w700))),
      );

  Widget _judulBagian(String judul, String sub) => Row(children: [
        Container(
            width: 4,
            height: 30,
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.goldMain, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(99))),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(judul,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.emeraldDark)),
          Text(sub,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary)),
        ])),
      ]);

  BoxDecoration _kartu({bool mint = false}) => BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: mint
                ? const [Color(0xFFE9F6EF), Color(0xFFFFF8E1)]
                : const [Colors.white, Color(0xFFF4FAF5)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7C873), width: .9),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14064E3B), blurRadius: 10, offset: Offset(0, 3))
        ],
      );

  Widget _labelContoh() => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: AppColors.goldMain)),
        child: const Text('PRATINJAU DATA CONTOH',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 9.5,
                letterSpacing: .6,
                fontWeight: FontWeight.w800,
                color: AppColors.goldDark)),
      );

  Widget _bannerMenunggu() => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(10),
        decoration: _kartu(mint: true),
        child: const Row(children: [
          Icon(Icons.hourglass_top_rounded,
              size: 17, color: AppColors.goldDark),
          SizedBox(width: 7),
          Expanded(
              child: Text(
                  'Rencana Modul Ajar tampil. Bukti jurnal menunggu '
                  'jalur server pantauan dikirim.',
                  style: TextStyle(fontSize: 11.5))),
        ]),
      );

  Widget _ringkasan() {
    final jurnal = _summary['journals_total'];
    final modul = _int(_summary['modules_total']);
    final siap = _int(_summary['modules_published']);
    final rasioSiap = modul > 0 ? (siap / modul).clamp(0.0, 1.0) : 0.0;
    final rencanaPertemuan = _items.fold<int>(
        0, (total, item) => total + _int(item['planned_meetings']));

    Widget stat(IconData icon, String nilai, String label) => Expanded(
          child: Row(children: [
            Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.12),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: .7),
              ),
              child: Icon(icon, size: 14, color: AppColors.goldLight),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(nilai,
                      maxLines: 1,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 9.5, height: 1.08)),
                ],
              ),
            ),
          ]),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF04382B),
                AppColors.emeraldDeep,
                Color(0xFF0E6B50)
              ],
              stops: [
                0,
                .55,
                1
              ]),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppColors.goldMain, width: .9),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33064E3B), blurRadius: 14, offset: Offset(0, 5))
          ],
        ),
        child: Stack(children: [
          // Hiasan lingkaran samar, tenang, tidak bergerak.
          Positioned(
            right: -34,
            top: -42,
            child: Container(
              width: 118,
              height: 118,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.goldLight.withOpacity(.15), width: 11),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: -46,
            child: Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFDE68A), AppColors.goldMain]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.insights_rounded,
                      size: 17, color: AppColors.emeraldDark),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kinerja Mengajar Saya',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                height: 1.1,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 2),
                        Text('Rencana, jurnal, dan modul siap',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5,
                                height: 1.1)),
                      ]),
                ),
              ]),
              const SizedBox(height: 11),
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                // Lingkaran modul siap: angka besar, langsung terbaca.
                SizedBox(
                  width: 74,
                  height: 74,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: rasioSiap,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white.withOpacity(.14),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.goldMain),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$siap/$modul',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              height: 1,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      const Text('modul siap',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 8.5, height: 1)),
                    ]),
                  ]),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(children: [
                    Row(children: [
                      stat(
                          Icons.edit_note_rounded,
                          jurnal == null ? '—' : '${_int(jurnal)}',
                          'jurnal terisi'),
                      const SizedBox(width: 8),
                      stat(Icons.auto_stories_rounded, '$modul', 'modul ajar'),
                    ]),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Divider(height: 1, color: Colors.white24),
                    ),
                    Row(children: [
                      stat(Icons.route_rounded, '${_items.length}',
                          'mapel-kelas'),
                      const SizedBox(width: 8),
                      stat(Icons.event_note_rounded, '$rencanaPertemuan',
                          'rencana pertemuan'),
                    ]),
                  ]),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _terakhirCard() {
    final j = _terakhir;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: _kartu(mint: true),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                  shape: BoxShape.circle),
              child: const Icon(Icons.history_rounded,
                  size: 15, color: Colors.white)),
          const SizedBox(width: 7),
          const Expanded(
              child: Text('Terakhir Mengajar',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emeraldDark))),
          if (j != null)
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: Colors.white70,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0xFFE7C873))),
                child: Text(_tanggal(j['date']),
                    style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark))),
        ]),
        const SizedBox(height: 8),
        if (j == null)
          const Text(
              'Belum ada jurnal tercatat. Sesudah mengajar, isi Jurnal '
              'supaya pembahasan terakhir selalu ingat di sini.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
        else ...[
          Text('${j['subject_name']} • ${j['class_name']}',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.emeraldDeep)),
          const SizedBox(height: 2),
          Text('Pembahasan: ${j['material']}',
              style: const TextStyle(fontSize: 12.5, height: 1.3)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _pil(
                Icons.assignment_rounded,
                '${j['task']}'.trim().isEmpty
                    ? 'Tidak ada tugas'
                    : 'Tugas: ${j['task']}',
                '${j['task']}'.trim().isEmpty
                    ? AppColors.emeraldSoft
                    : AppColors.goldSoft),
            if ('${j['next_material'] ?? ''}'.trim().isNotEmpty)
              _pil(Icons.arrow_forward_rounded,
                  'Berikutnya: ${j['next_material']}', AppColors.emeraldSoft),
          ]),
        ],
      ]),
    );
  }

  Widget _pil(IconData icon, String text, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0xFFE7C873), width: .7)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: AppColors.emeraldDeep),
          const SizedBox(width: 4),
          Flexible(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600))),
        ]),
      );

  Widget _itemCard(Map<String, dynamic> item) {
    final planned = _list(item['planned']);
    final plannedMeetings = _int(item['planned_meetings']);
    final journalCount = item['journal_count'];
    final j = item['last_journal'] is Map
        ? Map<String, dynamic>.from(item['last_journal'] as Map)
        : null;
    final persen = (journalCount != null && plannedMeetings > 0)
        ? (_int(journalCount) / plannedMeetings).clamp(0.0, 1.0)
        : null;
    final kode = '${item['subject_code'] ?? ''}'.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: _kartu(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.goldMain, width: .8)),
            child: Text(kode.isEmpty ? '•' : kode,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 9),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('${item['subject_name']}',
                    style: const TextStyle(
                        fontSize: 13,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldDark)),
                const SizedBox(height: 3),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(99)),
                    child: Text('${item['class_name']}',
                        style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldDeep))),
              ])),
          if (persen != null)
            SizedBox(
                width: 42,
                height: 42,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                      value: persen,
                      strokeWidth: 4,
                      backgroundColor: AppColors.emeraldSoft,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.goldMain)),
                  Text('${(persen * 100).round()}%',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emeraldDeep)),
                ])),
        ]),
        const SizedBox(height: 8),
        _baris(
            Icons.auto_stories_rounded,
            'Rencana',
            planned.isEmpty
                ? 'Belum ada Modul Ajar'
                : planned.map((p) => '${p['title']}').join(' • ') +
                    (plannedMeetings > 0
                        ? ' ($plannedMeetings pertemuan)'
                        : ''),
            false),
        _baris(
            Icons.edit_note_rounded,
            'Bukti jurnal',
            j == null
                ? (journalCount == null
                    ? 'Menunggu server'
                    : 'Belum ada jurnal')
                : 'Pertemuan ${j['meeting']} • ${_tanggal(j['date'])} • '
                    '${j['material']}',
            false),
        if (j != null)
          _baris(
              Icons.assignment_rounded,
              'Tugas',
              '${j['task']}'.trim().isEmpty
                  ? 'Tidak ada tugas'
                  : '${j['task']}',
              false),
        _baris(
            Icons.arrow_forward_rounded,
            'Berikutnya',
            j != null && '${j['next_material'] ?? ''}'.trim().isNotEmpty
                ? '${j['next_material']}'
                : planned.isNotEmpty
                    ? '${planned.first['title']}'
                    : 'Buat Modul Ajar dulu',
            true),
      ]),
    );
  }

  Widget _baris(IconData icon, String label, String isi, bool akhir) =>
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Column(children: [
            Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                    color: akhir ? AppColors.goldSoft : AppColors.emeraldSoft,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFE7C873), width: .7)),
                child: Icon(icon,
                    size: 13,
                    color: akhir ? AppColors.goldDark : AppColors.emeraldDeep)),
            if (!akhir)
              Expanded(
                  child: Container(
                      width: 1.4,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: const Color(0xFFCFE3D6))),
          ]),
          const SizedBox(width: 8),
          Expanded(
              child: Padding(
            padding: EdgeInsets.only(bottom: akhir ? 1 : 7, top: 0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 9,
                      letterSpacing: .7,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldDark)),
              const SizedBox(height: 1),
              Text(isi, style: const TextStyle(fontSize: 11.5, height: 1.3)),
            ]),
          )),
        ]),
      );

  Widget _kosong(IconData icon, String text) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Icon(icon, size: 34, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
        ]),
      );
}
