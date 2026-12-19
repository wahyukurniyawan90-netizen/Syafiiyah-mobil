import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';

class CbtWebViewScreen extends StatefulWidget {
  final String title;
  final String url;

  const CbtWebViewScreen({
    super.key,
    this.title = 'Portal SyafiiyahCBT',
    this.url = ApiClient.webCbtUrl,
  });

  @override
  State<CbtWebViewScreen> createState() => _CbtWebViewScreenState();
}

class _CbtWebViewScreenState extends State<CbtWebViewScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  String? _error;
  String _currentUrl = '';

  /// Domain sekolah yang boleh tetap di dalam aplikasi.
  bool _isSchoolUrl(Uri uri) {
    final host = uri.host.toLowerCase();
    return host == 'smksalafiyahsyafiiyah.sch.id' ||
        host.endsWith('.smksalafiyahsyafiiyah.sch.id');
  }

  Future<void> _openExternal(Uri uri) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tautan tidak bisa dibuka di browser.')));
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.surfaceBg)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageStarted: (u) {
            if (mounted) setState(() { _currentUrl = u; _error = null; });
          },
          onWebResourceError: (e) {
            if (mounted && e.isForMainFrame != false) {
              setState(() => _error =
                  'Portal tidak bisa dimuat. Periksa koneksi lalu muat ulang.');
            }
          },
          onHttpError: (e) {
            // Hanya error halaman utama; gambar/skrip gagal
            // (404 favicon dll) jangan menutup portal.
            if (mounted &&
                (_currentUrl.isEmpty ||
                    e.request?.uri.toString() == _currentUrl)) {
              setState(() => _error =
                  'Portal membalas error ${e.response?.statusCode ?? ''}. Coba muat ulang.');
            }
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            if (uri == null) return NavigationDecision.prevent;
            if (uri.scheme != 'http' && uri.scheme != 'https') {
              _openExternal(uri);
              return NavigationDecision.prevent;
            }
            // Tautan luar domain sekolah dibuka di browser luar,
            // bukan menelan WebView ujian.
            if (!_isSchoolUrl(uri)) {
              _openExternal(uri);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(
        title: widget.title,
        // Satu tombol kembali: mundur riwayat portal dulu,
        // habis riwayat baru keluar halaman.
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () async {
            if (await _controller.canGoBack()) {
              await _controller.goBack();
            } else if (mounted) {
              Navigator.of(this.context).pop();
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Buka di Browser Luar',
            onPressed: () => _openExternal(
                Uri.parse(_currentUrl.isEmpty ? widget.url : _currentUrl)),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: Column(children: [
        if (_progress < 100)
          LinearProgressIndicator(
            value: _progress / 100,
            minHeight: 3,
            backgroundColor: AppColors.emeraldDark,
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppColors.goldLight),
          ),
        Expanded(
          child: _error == null
              ? WebViewWidget(controller: _controller)
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off_rounded,
                      size: 44, color: AppColors.goldDark),
                  const SizedBox(height: 12),
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _error = null);
                      _controller.reload();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text('Muat Ulang'),
                  ),
                ]),
              ),
            ),
        ),
      ]),
    );
  }
}
