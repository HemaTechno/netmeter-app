import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'audit.dart';
import 'store.dart';
import 'theme.dart';

/// تبويب صفحة الراوتر: الصفحة الأصلية من الراوتر جوه التطبيق، وحواليها شريط بتاعنا.
class RouterPageTab extends StatefulWidget {
  const RouterPageTab({super.key, this.initialMenu});
  final String? initialMenu;

  @override
  State<RouterPageTab> createState() => RouterPageTabState();
}

class RouterPageTabState extends State<RouterPageTab> with AutomaticKeepAliveClientMixin {
  WebViewController? _controller;
  String _host = '192.168.1.1';
  String _status = '';
  bool _ready = false;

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
        onPageFinished: (url) {
          if (mounted) setState(() => _status = 'الصفحة جاهزة');
        },
        onWebResourceError: (e) {
          if (mounted) setState(() => _status = 'الصفحة مش راضية تفتح: ${e.description}');
        },
      ))
      ..loadRequest(Uri.parse('http://$host/'));
    if (!mounted) return;
    setState(() {
      _controller = c;
      _host = host;
      _ready = true;
    });
  }

  Future<void> reload() async => _controller?.reload();

  Future<void> _fillLogin() async {
    final c = _controller;
    if (c == null) return;
    final creds = await Store.loadCreds(_host);
    if (creds == null) {
      setState(() => _status = 'مفيش بيانات محفوظة. اقفل التطبيق وافتحه واكتبها.');
      return;
    }
    final js = '''
(function(){
  function vis(e){var r=e.getBoundingClientRect();return r.width>0&&r.height>0;}
  var pw=[].slice.call(document.querySelectorAll('input[type=password]')).filter(vis)[0];
  var cands=[].slice.call(document.querySelectorAll('input[type=text],input[type=tel],input:not([type])')).filter(vis);
  var uu=null;
  for(var i=0;i<cands.length;i++){
    var n=((cands[i].name||'')+' '+(cands[i].id||'')+' '+(cands[i].placeholder||'')).toLowerCase();
    if(/user|name|account|login|admin/.test(n)){uu=cands[i];break;}
  }
  if(!uu&&cands.length)uu=cands[0];
  function set(el,v){if(!el)return false;el.focus();el.value=v;
    el.dispatchEvent(new Event('input',{bubbles:true}));
    el.dispatchEvent(new Event('change',{bubbles:true}));return true;}
  var a=set(uu,${jsonEncode(creds['u'])}),b=set(pw,${jsonEncode(creds['p'])});
  return JSON.stringify({u:a,p:b});
})()
''';
    try {
      final res = await c.runJavaScriptReturningResult(js);
      final s = res.toString();
      final okU = s.contains('"u":true') || s.contains('\\"u\\":true');
      final okP = s.contains('"p":true') || s.contains('\\"p\\":true');
      setState(() {
        if (okU && okP) {
          _status = 'تمت تعبئة البيانات. راجع الخانات قبل ما تدوس «دخول».';
        } else if (okP || okU) {
          _status = 'عبّيت خانة واحدة بس. كمّل التانية بنفسك.';
        } else {
          _status = 'مش لاقي خانات دخول في الصفحة دي — اكتب البيانات بنفسك.';
        }
      });
    } catch (e) {
      setState(() => _status = 'مقدرتش أعبّي الخانات: $e');
    }
  }

  Future<void> _readStats() async {
    final c = _controller;
    if (c == null) return;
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              IconButton(
                tooltip: 'تحديث',
                onPressed: () => c?.reload(),
                icon: const Icon(Icons.refresh, size: 20, color: C.txt),
              ),
              IconButton(
                tooltip: 'تعبئة الدخول',
                onPressed: _fillLogin,
                icon: const Icon(Icons.key_outlined, size: 20, color: C.txt),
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
                  style: const TextStyle(fontSize: 11.5, color: C.muted),
                ),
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
