import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'store.dart';
import 'theme.dart';

/// تبويب تغيير كلمة السر: بيولّد باسورد قوي، ويفتح صفحة الراوتر على المكان
/// الموثّق في دليل TP-Link. الحفظ بيحصل بإيد المستخدم جوه صفحة الراوتر.
class PasswordTab extends StatefulWidget {
  const PasswordTab({super.key, this.onOpenRouter});
  final void Function(String? menuHint)? onOpenRouter;

  @override
  State<PasswordTab> createState() => _PasswordTabState();
}

class _PasswordTabState extends State<PasswordTab> {
  String _target = 'wifi';
  String _generated = '';
  final _len = 14;

  static const _lower = 'abcdefghijkmnpqrstuvwxyz';
  static const _upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const _digits = '23456789';
  static const _symbols = '!@#%*-_?';

  String _generate() {
    final rnd = Random.secure();
    final all = _lower + _upper + _digits + _symbols;
    final chars = <String>[
      _lower[rnd.nextInt(_lower.length)],
      _upper[rnd.nextInt(_upper.length)],
      _digits[rnd.nextInt(_digits.length)],
      _symbols[rnd.nextInt(_symbols.length)],
    ];
    while (chars.length < _len) {
      chars.add(all[rnd.nextInt(all.length)]);
    }
    chars.shuffle(rnd);
    return chars.join();
  }

  Future<void> _copy() async {
    if (_generated.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _generated));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('اتنسخ. الصقه في صفحة الراوتر.'), backgroundColor: C.card2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWifi = _target == 'wifi';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          title: 'تغيير كلمة السر',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('إيه اللي عايز تغيّره؟',
                  style: TextStyle(fontSize: 12.5, color: C.muted)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: _choice('wifi', 'باسورد الواي فاي'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _choice('admin', 'باسورد دخول الراوتر'),
                ),
              ]),
            ],
          ),
        ),
        AppCard(
          title: 'باسورد جديد',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0C1526),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.line),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    _generated.isEmpty ? '—' : _generated,
                    style: const TextStyle(
                        fontSize: 16, fontFamily: 'monospace', color: C.txt, letterSpacing: 1),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => setState(() => _generated = _generate()),
                    style: FilledButton.styleFrom(
                        backgroundColor: C.accent, foregroundColor: const Color(0xFF04120C)),
                    child: const Text('ولّد باسورد قوي'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: _generated.isEmpty ? null : _copy, child: const Text('انسخ')),
              ]),
              const Note('١٤ حرف فيهم كابيتال وسمول وأرقام ورموز، من غير حروف بتتلخبط زي l و1 وO و0.'),
            ],
          ),
        ),
        AppCard(
          title: 'الخطوات',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'التطبيق مش بيغيّر الباسورد من نفسه، ومش بيكتب أي باسورد في صفحة الراوتر — لأن صفحات الراوتر بتختلف من نسخة سوفت وير للتانية، وأي محاولة تلقائية ممكن تسيب شبكتك مقفولة. إحنا بنولّد باسورد قوي ونوصّلك للمكان الصح، وإنت بتلصقه وتدوس حفظ.',
                style: TextStyle(fontSize: 12.5, color: C.muted, height: 1.7),
              ),
              const SizedBox(height: 10),
              Mono(isWifi
                  ? 'Advanced > Wireless > Wireless Settings'
                  : 'Advanced > System Tools > Change the Administrator Account'),
              const SizedBox(height: 6),
              Text(
                isWifi
                    ? 'غيّر كلمة السر في خانة Wireless Password، وبعدها كل جهاز واصل بالواي فاي هيتفصل ويرجع يتصل بالباسورد الجديد.'
                    : 'غيّر كلمة سر حساب الأدمن، وبعد كده استخدمها في التطبيق. لو نسيتها، الحل الوحيد ضبط المصنع من زر RESET.',
                style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.7),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => widget.onOpenRouter?.call(isWifi ? 'wireless' : 'admin'),
                  style: FilledButton.styleFrom(
                      backgroundColor: C.accent2, foregroundColor: const Color(0xFF04121F)),
                  child: const Text('افتح صفحة الراوتر عند المكان ده'),
                ),
              ),
              const Note('بعد ما تحفظ، ارجع لتبويب «الفحص» واعمل قياس قبل/بعد لو غيّرت حاجة بتأثر على السرعة.'),
            ],
          ),
        ),
        AppCard(
          title: 'باسورد التطبيق نفسه',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'لو غيّرت باسورد دخول الراوتر، حدّثه هنا عشان التطبيق يفضل يعرف يدخل.',
                style: TextStyle(fontSize: 12.5, color: C.muted, height: 1.7),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final host = await Store.get('router_host') ?? '192.168.1.1';
                    await Store.clearCreds(host);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('اتمسحت بيانات الدخول المحفوظة. اقفل التطبيق وافتحه لتكتبها من جديد.'),
                      backgroundColor: C.card2,
                    ));
                  },
                  child: const Text('امسح بيانات الدخول المحفوظة'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _choice(String value, String label) {
    final on = _target == value;
    return InkWell(
      onTap: () => setState(() => _target = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? const Color(0xFF152A45) : const Color(0xFF0C1526),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? C.accent2 : C.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                color: on ? C.txt : C.muted,
                fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
      ),
    );
  }
}
