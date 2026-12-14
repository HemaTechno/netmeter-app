import 'package:flutter/material.dart';

import 'main.dart';
import 'origin.dart';
import 'store.dart';
import 'theme.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _host = TextEditingController(text: '192.168.1.1');
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _host.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final host = _host.text.trim().isEmpty ? '192.168.1.1' : _host.text.trim();
    final user = _user.text.trim();
    final pass = _pass.text;
    if (user.isEmpty || pass.isEmpty) {
      setState(() => _error = 'اكتب اسم المستخدم وكلمة السر.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await Store.saveCreds(host, user, pass);
    await Store.set('router_host', host);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.line),
                ),
                child: const Icon(Icons.router_outlined, color: C.accent, size: 32),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text('مقياس النت',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.txt)),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text('تشخيص الاتصال وإعدادات الراوتر',
                  style: TextStyle(fontSize: 12.5, color: C.muted)),
            ),
            const SizedBox(height: 24),
            AppCard(
              title: 'بيانات الراوتر',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _host,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'IP الراوتر'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _user,
                    decoration: const InputDecoration(labelText: 'اسم المستخدم', hintText: 'admin'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _pass,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'كلمة السر'),
                  ),
                  if (_error != null) Note(_error!, color: C.bad),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _start,
                      style: FilledButton.styleFrom(
                          backgroundColor: C.accent,
                          foregroundColor: const Color(0xFF04120C),
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: Text(_busy ? '...' : 'ابدأ'),
                    ),
                  ),
                  const Note('بتتخزن على الموبايل بس، مشفّرة بمفتاح جوه Android Keystore، ومش بتتبعت لأي سيرفر.'),
                  const Note(autofillPausedNote, color: C.warn),
                  const Note(plainHttpWarning, color: C.muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
