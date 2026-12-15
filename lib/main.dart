import 'package:flutter/material.dart';

import 'audit.dart';
import 'compare.dart';
import 'measure.dart';
import 'password.dart';
import 'router.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // مسح أي بيانات دخول راوتر اتخزنت في نسخة قديمة.
  await Store.purgeLegacyCredentials();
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
      home: const HomeShell(),
    );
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
