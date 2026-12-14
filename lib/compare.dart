import 'dart:convert';

import 'package:flutter/material.dart';

import 'measure.dart';
import 'store.dart';
import 'theme.dart';

class CompareTab extends StatefulWidget {
  const CompareTab({super.key});
  @override
  State<CompareTab> createState() => _CompareTabState();
}

class _CompareTabState extends State<CompareTab> {
  List<RunResult> _runs = [];

  @override
  void initState() {
    super.initState();
    _load();
    runsRevision.addListener(_load);
  }

  @override
  void dispose() {
    runsRevision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final raw = await Store.get('runs');
    final list = <RunResult>[];
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final e in decoded) {
          if (e is Map) list.add(RunResult.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    if (mounted) setState(() => _runs = list);
  }

  Future<void> _clear() async {
    await Store.remove('runs');
    runsRevision.value++;
    await _load();
  }

  String _fmt(double? v, [int d = 1]) => v == null ? '—' : v.toStringAsFixed(d);

  String _time(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  Widget _bar(String label, double value, double max, String text) {
    final w = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 11.5, color: C.muted))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: w,
                minHeight: 7,
                backgroundColor: const Color(0xFF1B2740),
                valueColor: const AlwaysStoppedAnimation<Color>(C.accent),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(text, textAlign: TextAlign.left, style: const TextStyle(fontSize: 11.5, color: C.muted)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxDown = _runs.fold<double>(1, (m, r) => r.down > m ? r.down : m);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          title: 'مقارنة قبل وبعد',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'اعمل قياس قبل التغيير واحفظه باسم «قبل»، وبعد التغيير احفظه باسم «بعد». المقارنة بتوريك الفرق في الأرقام، والفرق نفسه مؤشر مش إثبات لوحده.',
                style: TextStyle(fontSize: 12.5, color: C.muted, height: 1.7),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      final shell = context.findAncestorStateOfType<State>();
                      // التبديل للقياس بيحصل من التبويبات فوق.
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('روح تبويب «القياس» واعمل قياس، وبعدها احفظه.'),
                        backgroundColor: C.card2,
                      ));
                      shell?.setState(() {});
                    },
                    child: const Text('روح للقياس'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: _clear, child: const Text('مسح الكل')),
              ]),
            ],
          ),
        ),
        if (_runs.isEmpty)
          AppCard(
            child: Text('لسه مفيش قياسات محفوظة.', style: const TextStyle(fontSize: 12.5, color: C.muted)),
          )
        else ...[
          ..._runs.reversed.map((r) => AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(r.label.isEmpty ? 'قياس' : r.label,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: C.txt)),
                        ),
                        Text('${_time(r.at)} · ${r.mode == 'full' ? 'كامل' : 'سريع'}',
                            style: const TextStyle(fontSize: 11, color: C.muted)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _bar('تحميل', r.down, maxDown, _fmt(r.down)),
                    _bar('رفع', r.up, maxDown, _fmt(r.up)),
                    _bar('استجابة', (r.ping ?? 0).clamp(0, 300).toDouble(), 300, _fmt(r.ping, 0)),
                    _bar('تحت الحمل', (r.loaded ?? 0).clamp(0, 400).toDouble(), 400, _fmt(r.loaded, 0)),
                  ],
                ),
              )),
          if (_runs.length >= 2) _deltaCard(_runs[_runs.length - 2], _runs.last),
        ],
      ],
    );
  }

  Widget _deltaCard(RunResult a, RunResult b) {
    Widget row(String label, double? av, double? bv, String unit, bool higherBetter) {
      if (av == null || bv == null) return const SizedBox.shrink();
      final d = bv - av;
      final good = higherBetter ? d > 0 : d < 0;
      final color = d.abs() < 0.05 ? C.muted : (good ? C.good : C.bad);
      final arrow = d > 0 ? '▲' : d < 0 ? '▼' : '=';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: C.txt)),
            Text('${_fmt(av, 0)} ← ${_fmt(bv, 0)} $unit  $arrow ${_fmt(d.abs(), 0)}',
                style: TextStyle(fontSize: 13, color: color)),
          ],
        ),
      );
    }

    return AppCard(
      title: 'الفرق بين آخر قياسين',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('بين «${a.label}» و«${b.label}»', style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 4),
          row('التحميل', a.down, b.down, 'ميجابت', true),
          row('الرفع', a.up, b.up, 'ميجابت', true),
          row('زمن الاستجابة', a.ping, b.ping, 'مللي', false),
          row('زمن تحت الحمل', a.loaded, b.loaded, 'مللي', false),
          row('التذبذب', a.jitter, b.jitter, 'مللي', false),
          const Note('الفرق بين قياسين مؤشر، مش إثبات. لو الفرق صغير، جرّب تقيس تاني في نفس المكان ونفس الوقت من اليوم.'),
        ],
      ),
    );
  }
}
