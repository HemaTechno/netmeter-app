import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'audit.dart';
import 'origin.dart';
import 'store.dart';
import 'theme.dart';

/// تبويب صفحة الراوتر: الصفحة الأصلية من الراوتر جوه التطبيق، وحواليها شريط بتاعنا.
///
/// مفيش تعبئة بيانات دخول في النسخة دي. قراءة أرقام الخط مسموحة بس لو
/// الصفحة الحالية هي أصل الراوتر المضبوط (شوف origin.dart)، وأي انتقال
/// لموقع تاني بيتقفل.
class RouterPageTab extends StatefulWidget {
  const RouterPageTab({super.key});

  @override
  State<RouterPageTab> createState() => RouterPageTabState();
}

class RouterPageTabState extends State<RouterPageTab> with AutomaticKeepAliveClientMixin {
  WebViewController? _controller;
  String _host = '192.168.1.1';
  final TextEditingController _hostController = TextEditingController();
  String _status = '';
  bool _ready = false;
  bool _blockedNotice = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final saved = await Store.get('router_host');
    final host = (saved == null || saved.isEmpty) ? '192.168.1.1' : saved;
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (req) {
          final uri = Uri.tryParse(req.url);
          if (uri == null) return NavigationDecision.prevent;
          if (uri.scheme == 'about') return NavigationDecision.navigate;
          if (isConfiguredRouterOrigin(uri, host)) return NavigationDecision.navigate;
          if (mounted) {
            setState(() {
              _blockedNotice = true;
              _status = 'اتقفل انتقال لموقع تاني (${uri.host}). التطبيق بيفتح صفحة الراوتر بس.';
            });
          }
          return NavigationDecision.prevent;
        },
        onPageFinished: (url) {
          if (!mounted) return;
          final uri = Uri.tryParse(url);
          final ok = uri != null && isConfiguredRouterOrigin(uri, host);
          setState(() {
            _blockedNotice = !ok && uri != null && uri.scheme != 'about';
            _status = ok ? 'الصفحة جاهزة' : 'الصفحة الحالية مش أصل الراوتر — قراءة الأرقام مقفولة.';
          });
        },
        onWebResourceError: (e) {
          if (mounted) setState(() => _status = 'الصفحة مش راضية تفتح: ${e.description}');
        },
      ))
      ..loadRequest(routerUri(host));
    if (!mounted) return;
    setState(() {
      _controller = c;
      _host = host;
      _hostController.text = host;
      _ready = true;
    });
  }

  Future<void> _saveHost() async {
    final v = _hostController.text.trim();
    if (v.isEmpty) return;
    await Store.set('router_host', v);
    await _boot();
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  Future<void> reload() async => _controller?.reload();

  Future<bool> _currentPageIsRouter() async {
    final c = _controller;
    if (c == null) return false;
    try {
      final url = await c.currentUrl();
      if (url == null) return false;
      final uri = Uri.tryParse(url);
      return uri != null && isConfiguredRouterOrigin(uri, _host);
    } catch (_) {
      return false;
    }
  }

  Future<void> _readStats() async {
    final c = _controller;
    if (c == null) return;
    if (!await _currentPageIsRouter()) {
      setState(() => _status = 'مش هقرا أرقام من صفحة مش أصل الراوتر. افتح صفحة الراوتر الأول.');
      return;
    }
    try {
      final res = await c.runJavaScriptReturningResult("(document.body && document.body.innerText) || ''");
      var text = res is String ? res : res.toString();
      if (text.length > 1 && text.startsWith('"') && text.endsWith('"')) {
        try {
          text = jsonDecode(text) as String;
        } catch (_) {}
      }
      if (text.trim().length < 10) {
        setState(() => _status = 'الصفحة لسه فاضية. استنى تحميلها واضغط تاني.');
        return;
      }
      final parsed = parseRouterText(text);
      await Store.set('router_raw', text);
      if (!parsed.isEmpty) await Store.set('router_stats', jsonEncode(parsed.toJson()));
      statsRevision.value++;
      setState(() => _status = parsed.isEmpty
          ? 'قريت الصفحة بس مالقيتش أرقام خط فيها. جرّب صفحة الحالة أو إحصائيات الخط.'
          : 'قريت أرقام الخط. شوف تبويب «الفحص».');
    } catch (e) {
      setState(() => _status = 'مقدرتش أقرا الصفحة: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = _controller;
    return Column(
      children: [
        Container(
          color: C.card,
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
          child: Row(
            children: [
              const Text('عنوان الراوتر', style: TextStyle(fontSize: 11.5, color: C.muted)),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _hostController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    hintText: '192.168.1.1',
                  ),
                ),
              ),
              const SizedBox(width: 6),
              TextButton(onPressed: _saveHost, child: const Text('حفظ')),
            ],
          ),
        ),
        Container(
          color: C.card,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              IconButton(
                tooltip: 'تحديث',
                onPressed: () => c?.reload(),
                icon: const Icon(Icons.refresh, size: 20, color: C.txt),
              ),
              IconButton(
                tooltip: 'اقرأ أرقام الخط',
                onPressed: _readStats,
                icon: const Icon(Icons.analytics_outlined, size: 20, color: C.txt),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _status.isEmpty ? 'http://$_host' : _status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: _blockedNotice ? C.warn : C.muted),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          color: const Color(0xFF2A1F08),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_open_outlined, size: 15, color: C.warn),
              const SizedBox(width: 8),
              Expanded(
                child: Text(plainHttpWarning,
                    style: const TextStyle(fontSize: 11, color: Color(0xFFFFD28A), height: 1.6)),
              ),
            ],
          ),
        ),
        Expanded(
          child: !_ready || c == null
              ? const Center(child: CircularProgressIndicator(color: C.accent))
              : WebViewWidget(controller: c),
        ),
      ],
    );
  }
}
