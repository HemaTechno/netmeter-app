import 'package:flutter/material.dart';

import 'audit.dart';
import 'compare.dart';
import 'measure.dart';
import 'password.dart';
import 'router.dart';
import 'setup.dart';
import 'store.dart';
import 'theme.dart';

void main() {
  runApp(const NetMeterApp());
}

class NetMeterApp extends StatelessWidget {
  const NetMeterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مقياس النت',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const StartGate(),
    );
  }
}

/// أول ما التطبيق يفتح: لو فيه بيانات محفوظة يدخل على طول، وإلا شاشة الإعداد.
class StartGate extends StatefulWidget {
  const StartGate({super.key});
  @override
  State<StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<StartGate> {
  bool? _ready;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final host = await Store.get('router_host');
    final has = host == null || host.isEmpty ? false : await Store.hasCreds(host);
    if (mounted) setState(() => _ready = has);
  }

  @override
  Widget build(BuildContext context) {
    if (_ready == null) {
      return const Scaffold(
        backgroundColor: C.bg,
        body: Center(child: CircularProgressIndicator(color: C.accent)),
      );
    }
    return _ready! ? const HomeShell() : const SetupScreen();
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 5, vsync: this);
  final GlobalKey<RouterPageTabState> _routerKey = GlobalKey<RouterPageTabState>();

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        foregroundColor: C.txt,
        elevation: 0,
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('مقياس النت', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text('تشخيص الاتصال وإعدادات الراوتر', style: TextStyle(fontSize: 11.5, color: C.muted)),
          ],
        ),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: C.accent,
          labelColor: C.txt,
          unselectedLabelColor: C.muted,
          tabs: const [
            Tab(text: 'الفحص'),
            Tab(text: 'كلمة السر'),
            Tab(text: 'صفحة الراوتر'),
            Tab(text: 'القياس'),
            Tab(text: 'قبل / بعد'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          const AuditTab(),
          PasswordTab(onOpenRouter: (_) {
            _tabs.animateTo(2);
            _routerKey.currentState?.reload();
          }),
          RouterPageTab(key: _routerKey),
          const MeasureTab(),
          const CompareTab(),
        ],
      ),
    );
  }
}
