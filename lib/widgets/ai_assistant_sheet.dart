import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/role_markers.dart';

class AiAssistantSheet extends StatefulWidget {
  final String? initialPrompt;

  const AiAssistantSheet({super.key, this.initialPrompt});

  static Future<void> show(BuildContext context, {String? initialPrompt}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AiAssistantSheet(initialPrompt: initialPrompt),
    );
  }

  @override
  State<AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}

class _AiAssistantSheetState extends State<AiAssistantSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _sending = false;

  String get _role => ApiClient.instance.currentRole;
  bool get _isStudent => _role == 'siswa';
  bool get _isPrincipal =>
      RoleMarkers.isPrincipal(ApiClient.instance.currentUser);

  /// Sapaan/judul persis peran — orang tua/admin/kepsek/PPL
  /// bukan disapa sebagai guru.
  String get _aiTitle => switch (_role) {
        'siswa' => 'Safiyah AI Santri',
        'guru' => _isPrincipal ? 'Syafiiyah AI Kepala Sekolah' : 'Syafiiyah AI Guru',
        'kepala_sekolah' => 'Syafiiyah AI Kepala Sekolah',
        'admin' => 'Syafiiyah AI Admin',
        'orang_tua' => 'Syafiiyah AI Orang Tua',
        'ppl' => 'Syafiiyah AI Peserta PPL',
        _ => 'Syafiiyah AI Sekolah',
      };

  String get _userName {
    final name =
        (ApiClient.instance.currentUser?['name'] ?? '').toString().trim();
    if (name.isNotEmpty) return name;
    return switch (_role) {
      'siswa' => 'Santri',
      'guru' => 'Bapak/Ibu Guru',
      'kepala_sekolah' => 'Bapak/Ibu Kepala Sekolah',
      'admin' => 'Admin Sekolah',
      'orang_tua' => 'Bapak/Ibu Wali Murid',
      'ppl' => 'Peserta PPL',
      _ => 'Pengguna',
    };
  }

  List<String> get _quickPrompts => switch (_role) {
        'siswa' => const [
            'Bantu Konsep & Cara Kerjakan PR',
            'Rangkum Materi TKJ & Umum',
            'Buatkan Latihan Soal CBT',
          ],
        'orang_tua' => const [
            'Jelaskan Cara Memantau Nilai Anak',
            'Tips Mendampingi Anak Belajar di Rumah',
            'Buatkan Pesan Sopan untuk Wali Kelas',
          ],
        'admin' => const [
            'Buatkan Pengumuman Sekolah',
            'Susun Surat Resmi Sekolah',
            'Ringkas Data untuk Laporan',
          ],
        'ppl' => const [
            'Bantu Susun RPP PPL',
            'Buatkan Jurnal Kegiatan PPL',
            'Tips Mengajar di Kelas',
          ],
        'kepala_sekolah' => const [
            'Buatkan Sambutan Kepala Sekolah',
            'Susun Agenda Rapat Guru',
            'Buatkan Pengumuman Resmi',
          ],
        'guru' => _isPrincipal
            ? const [
                'Buatkan Sambutan Kepala Sekolah',
                'Susun Agenda Rapat Guru',
                'Buatkan Pengumuman Resmi',
              ]
            : const [
                'Buatkan Materi PPT 5 Slide',
                'Susun Bank Soal CBT & Kunci Jawaban',
                'Buatkan Modul Ajar Kurikulum Merdeka',
              ],
        _ => const [
            'Buatkan Pengumuman Sekolah',
            'Jelaskan Informasi Sekolah',
          ],
      };

  String get _greeting => switch (_role) {
        'siswa' =>
          'Assalamu\'alaikum **$_userName**!\n\nSaya **Safiyah AI Santri (Tutor 24/7)** siap membimbing kamu:\n- Memahami konsep pelajaran TKJ & umum\n- Strategi mengerjakan PR & tugas mandiri\n- Latihan soal dan persiapan ujian CBT\n\nKetik pertanyaanmu atau pilih tombol cepat di atas!',
        'orang_tua' =>
          'Assalamu\'alaikum Wr. Wb. **$_userName**!\n\nSaya **Syafiiyah AI Orang Tua** siap membantu Bapak/Ibu:\n- Memahami perkembangan belajar anak\n- Tips mendampingi anak belajar di rumah\n- Menyusun pesan sopan untuk wali kelas\n\nSilakan ketik pertanyaan Bapak/Ibu.',
        'admin' =>
          'Assalamu\'alaikum Wr. Wb. **$_userName**!\n\nSaya **Syafiiyah AI Admin** siap membantu pengelolaan sekolah:\n- Menyusun pengumuman & surat resmi\n- Merapikan data dan laporan\n- Membuat agenda kegiatan sekolah',
        'ppl' =>
          'Assalamu\'alaikum **$_userName**!\n\nSaya **Syafiiyah AI Peserta PPL** siap membantu:\n- Menyusun RPP & materi ajar\n- Menulis jurnal kegiatan PPL\n- Persiapan mengajar di kelas',
        'kepala_sekolah' =>
          'Assalamu\'alaikum Wr. Wb. **$_userName**!\n\nSaya **Syafiiyah AI Kepala Sekolah** siap membantu Bapak/Ibu memimpin sekolah:\n- Sambutan & pengumuman resmi\n- Agenda rapat guru\n- Ringkasan untuk pengambilan keputusan',
        'guru' => _isPrincipal
            ? 'Assalamu\'alaikum Wr. Wb. **$_userName**!\n\nSaya **Syafiiyah AI Kepala Sekolah** siap membantu Bapak/Ibu memimpin sekolah:\n- Sambutan & pengumuman resmi\n- Agenda rapat guru\n- Ringkasan untuk pengambilan keputusan'
            : 'Assalamu\'alaikum Wr. Wb. Pak/Bu **$_userName**!\n\nSaya **Syafiiyah AI Guru** siap membantu Bapak/Ibu dalam:\n- **Pembuatan Presentasi PPT Interaktif**\n- **Penyusunan Bank Soal CBT & Kunci Jawaban Lengkap**\n- **Modul Ajar Kurikulum Merdeka & Administrasi KBM**\n\nSilakan ketik materi atau klik menu cepat di bawah!',
        _ =>
          'Assalamu\'alaikum **$_userName**!\n\nSaya **Syafiiyah AI Sekolah** siap membantu. Silakan ketik pertanyaanmu.',
      };

  String get _hint => switch (_role) {
        'siswa' => 'Tanyakan materi, PR, atau latihan CBT...',
        'orang_tua' => 'Tanyakan perkembangan anak atau tips belajar...',
        'admin' => 'Minta buatkan pengumuman, surat, atau ringkasan...',
        'ppl' => 'Tanyakan RPP, jurnal, atau persiapan mengajar...',
        'kepala_sekolah' => 'Minta sambutan, agenda rapat, atau pengumuman...',
        'guru' => _isPrincipal
            ? 'Minta sambutan, agenda rapat, atau pengumuman...'
            : 'Tanyakan materi, slide PPT, atau modul ajar...',
        _ => 'Ketik pertanyaanmu...',
      };

  @override
  void initState() {
    super.initState();
    _messages.add(_ChatMessage(isUser: false, text: _greeting));
    if (widget.initialPrompt != null &&
        widget.initialPrompt!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendMessage(widget.initialPrompt!);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _sending = true;
    });
    _scrollToBottom();

    try {
      // API /ai/chat hanya menerima message+context (belum ada
      // field messages), jadi riwayat terbatas diselipkan ringkas
      // di depan pertanyaan agar AI nyambung konteksnya.
      final history = _messages
          .where((m) => m.text != _greeting)
          .toList();
      var payload = text;
      if (history.length > 1) {
        final recent = history.length > 7
            ? history.sublist(history.length - 7, history.length - 1)
            : history.sublist(0, history.length - 1);
        final lines = recent.map((m) {
          final t = m.text.length > 300
              ? '${m.text.substring(0, 300)}…'
              : m.text;
          return '${m.isUser ? 'Pengguna' : 'AI'}: $t';
        }).join('\n');
        payload = 'Riwayat obrolan sebelumnya:\n$lines\n\n'
            'Pertanyaan terbaru: $text';
      }
      final reply = await ApiClient.instance.askAiAssistant(payload);
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(
          text: reply.isNotEmpty
              ? reply
              : 'Maaf, asisten belum dapat menghasilkan jawaban saat ini.',
          isUser: false,
        ));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(
          text: _friendlyError(e),
          isUser: false,
        ));
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  String _friendlyError(Object e) {
    if (e is ApiException) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        return 'Sesi Anda berakhir. Silakan masuk kembali, lalu coba lagi.';
      }
      if (e.statusCode == 429) {
        return 'AI sedang ramai dipakai. Tunggu sebentar, lalu coba lagi.';
      }
      if (e.statusCode >= 500) {
        return 'Server AI sedang bermasalah. Coba lagi beberapa saat lagi.';
      }
    }
    return 'Maaf, AI belum bisa menjawab. Periksa koneksi internet, lalu coba lagi.';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.88,
          padding: EdgeInsets.only(bottom: bottomInset),
          decoration: const BoxDecoration(
            color: AppColors.surfaceBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.emeraldDark, AppColors.emeraldMain],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _isStudent
                              ? AppColors.goldMain
                              : Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.auto_awesome,
                          color: _isStudent
                              ? AppColors.emeraldDark
                              : AppColors.goldLight,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _aiTitle,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _isStudent
                                        ? AppColors.goldLight
                                        : const Color(0xFF9333EA),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Text(
                                    _isStudent ? 'TUTOR 24/7' : 'AI AKTIF',
                                    style: TextStyle(
                                      color: _isStudent
                                          ? AppColors.emeraldDark
                                          : Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 9,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isStudent
                                  ? 'Asisten Belajar Cerdas • $_userName'
                                  : 'Asisten AI SMK Salafiyah Syafi\'iyah',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 10.8,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  itemCount: _quickPrompts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final prompt = _quickPrompts[i];
                    return ActionChip(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      label: Text(
                        prompt,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.emeraldDeep,
                        ),
                      ),
                      onPressed: () => _sendMessage(prompt),
                    );
                  },
                ),
              ),
              const SizedBox(height: 7),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.emeraldDeep,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Sedang menyiapkan jawaban...',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final msg = _messages[index];
                    if (msg.isUser) {
                      return Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12, left: 48),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldDeep,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            msg.text,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                height: 1.4),
                          ),
                        ),
                      );
                    }
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12, right: 16),
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome,
                                  size: 15, color: AppColors.emeraldMain),
                              const SizedBox(width: 6),
                              Text(
                                _aiTitle,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emeraldDeep,
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(
                                      ClipboardData(text: msg.text));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('Jawaban disalin ke clipboard'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: const Icon(Icons.copy_rounded,
                                    size: 16, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          MarkdownBody(
                            data: msg.text,
                            selectable: true,
                            onTapLink: (text, href, title) async {
                              final uri = Uri.tryParse(href ?? '');
                              var ok = false;
                              if (uri != null &&
                                  (uri.scheme == 'http' ||
                                      uri.scheme == 'https')) {
                                try {
                                  ok = await launchUrl(uri,
                                      mode: LaunchMode.externalApplication);
                                } catch (_) {
                                  ok = false;
                                }
                              }
                              if (!ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Tautan tidak bisa dibuka.')));
                              }
                            },
                            styleSheet: MarkdownStyleSheet(
                              p: const TextStyle(
                                fontSize: 12.5,
                                height: 1.48,
                                color: AppColors.textPrimary,
                              ),
                              strong: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.emeraldDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _sendMessage,
                        decoration: InputDecoration(
                          hintText: _hint,
                          hintStyle: const TextStyle(
                              fontSize: 12.5, color: AppColors.textMuted),
                          filled: true,
                          fillColor: AppColors.surfaceBg,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.emeraldDeep,
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: _sending
                            ? null
                            : () => _sendMessage(_controller.text),
                        icon: const Icon(Icons.send_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
