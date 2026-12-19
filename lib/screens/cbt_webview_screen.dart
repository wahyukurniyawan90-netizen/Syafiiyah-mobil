import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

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
            if (mounted) {
              setState(() => _error =
                  'Portal membalas error ${e.response?.statusCode ?? ''}. Coba muat ulang.');
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'Kembali',
            onPressed: () async {
              if (await _controller.canGoBack()) {
                await _controller.goBack();
              } else if (mounted) {
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Buka di Browser Luar',
            onPressed: () => launchUrl(
              Uri.parse(_currentUrl.isEmpty ? widget.url : _currentUrl),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress / 100,
                  backgroundColor: AppColors.emeraldDark,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.goldLight),
                ),
              )
            : null,
      ),
      body: _error == null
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
    );
  }
}
