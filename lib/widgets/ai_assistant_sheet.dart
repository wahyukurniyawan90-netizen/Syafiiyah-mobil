import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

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

  bool get _isStudent => ApiClient.instance.currentRole == 'siswa';
  String get _userName => (ApiClient.instance.currentUser?['name'] ??
          (_isStudent ? 'Santri' : 'Bapak/Ibu Guru'))
      .toString();

  List<String> get _quickPrompts => _isStudent
      ? const [
          'Bantu Konsep & Cara Kerjakan PR',
          'Rangkum Materi TKJ & Umum',
          'Buatkan Latihan Soal CBT',
        ]
      : const [
          'Buatkan Materi PPT 5 Slide',
          'Susun Bank Soal CBT & Kunci Jawaban',
          'Buatkan Modul Ajar Kurikulum Merdeka',
        ];

  @override
  void initState() {
    super.initState();
    _messages.add(_ChatMessage(
      isUser: false,
      text: _isStudent
          ? 'Assalamu\'alaikum **$_userName**!\n\nSaya **Safiyah AI Santri (Tutor 24/7)** siap membimbing kamu:\n- Memahami konsep pelajaran TKJ & umum\n- Strategi mengerjakan PR & tugas mandiri\n- Latihan soal dan persiapan ujian CBT\n\nKetik pertanyaanmu atau pilih tombol cepat di atas!'
          : 'Assalamu\'alaikum Wr. Wb. Pak/Bu **$_userName**!\n\nSaya **Syafiiyah AI Guru** siap membantu Bapak/Ibu dalam:\n- **Pembuatan Presentasi PPT Interaktif**\n- **Penyusunan Bank Soal CBT & Kunci Jawaban Lengkap**\n- **Modul Ajar Kurikulum Merdeka & Administrasi KBM**\n\nSilakan ketik materi atau klik menu cepat di bawah!',
    ));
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
      final reply = await ApiClient.instance.askAiAssistant(text);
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
                                    _isStudent
                                        ? 'Safiyah AI Santri'
                                        : 'Syafiiyah AI Guru',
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
                                    _isStudent
                                        ? 'TUTOR 24/7'
                                        : 'AI AKTIF',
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
                height: 38,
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
                                _isStudent
                                    ? 'Safiyah AI Santri'
                                    : 'Syafiiyah AI Guru',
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
                          hintText: _isStudent
                              ? 'Tanyakan materi, PR, atau latihan CBT...'
                              : 'Tanyakan materi, slide PPT, atau modul ajar...',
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
