import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'store.dart';
import 'theme.dart';

const String kCf = 'https://speed.cloudflare.com';

/// بيتغيّر لما قياس جديد يتحفظ، عشان تبويب المقارنة يتحدّث.
final ValueNotifier<int> runsRevision = ValueNotifier<int>(0);

class RunResult {
  final int at;
  final String mode;
  final String label;
  final double down;
  final double up;
  final double? ping;
  final double? jitter;
  final double? loaded;
  final double? delta;
  final int failed;
  final int probes;
  final int bytes;
  final bool capped;

  RunResult({
    required this.at,
    required this.mode,
    required this.label,
    required this.down,
    required this.up,
    this.ping,
    this.jitter,
    this.loaded,
    this.delta,
    required this.failed,
    required this.probes,
    required this.bytes,
    required this.capped,
  });

  Map<String, dynamic> toJson() => {
        'at': at,
        'mode': mode,
        'label': label,
        'down': down,
        'up': up,
        'ping': ping,
        'jitter': jitter,
        'loaded': loaded,
        'delta': delta,
        'failed': failed,
        'probes': probes,
        'bytes': bytes,
        'capped': capped,
      };

  factory RunResult.fromJson(Map<String, dynamic> m) => RunResult(
        at: (m['at'] as num?)?.toInt() ?? 0,
        mode: (m['mode'] as String?) ?? 'quick',
        label: (m['label'] as String?) ?? '',
        down: (m['down'] as num?)?.toDouble() ?? 0,
        up: (m['up'] as num?)?.toDouble() ?? 0,
        ping: (m['ping'] as num?)?.toDouble(),
        jitter: (m['jitter'] as num?)?.toDouble(),
        loaded: (m['loaded'] as num?)?.toDouble(),
        delta: (m['delta'] as num?)?.toDouble(),
        failed: (m['failed'] as num?)?.toInt() ?? 0,
        probes: (m['probes'] as num?)?.toInt() ?? 0,
        bytes: (m['bytes'] as num?)?.toInt() ?? 0,
        capped: (m['capped'] as bool?) ?? false,
      );
}

double? _median(List<double> v) {
  if (v.isEmpty) return null;
  final s = [...v]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

double _meanAbsDiff(List<double> v) {
  if (v.length < 2) return 0;
  var t = 0.0;
  for (var i = 1; i < v.length; i++) {
    t += (v[i] - v[i - 1]).abs();
  }
  return t / (v.length - 1);
}

class Engine {
  final http.Client _client = http.Client();
  bool _stop = false;
  int failed = 0;
  int probes = 0;
  int bytesDown = 0;
  int bytesUp = 0;

  void stop() => _stop = true;

  Future<double?> _probe() async {
    final sw = Stopwatch()..start();
    try {
      final r = await _client
          .get(Uri.parse('$kCf/__down?bytes=100&t=${DateTime.now().microsecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 7));
      if (r.statusCode != 200) {
        failed++;
        return null;
      }
      probes++;
      return sw.elapsedMicroseconds / 1000.0;
    } catch (_) {
      if (!_stop) failed++;
      return null;
    }
  }

  Future<RunResult> run(
    String mode,
    void Function(String phase, double fraction, double live) onProgress,
  ) async {
    _stop = false;
    failed = 0;
    probes = 0;
    bytesDown = 0;
    bytesUp = 0;

    final full = mode == 'full';
    final dlSeconds = full ? 12 : 6;
    final dlBudget = full ? 60000000 : 25000000;
    final upSeconds = full ? 7 : 4;
    final upBudget = full ? 20000000 : 8000000;
    final probeCount = full ? 12 : 8;

    onProgress('بيقيس زمن الاستجابة…', 0.04, 0);
    final idle = <double>[];
    for (var i = 0; i < probeCount && !_stop; i++) {
      final ms = await _probe();
      if (ms != null) idle.add(ms);
      onProgress('بيقيس زمن الاستجابة…', 0.04 + 0.18 * ((i + 1) / probeCount), 0);
    }

    onProgress('بيقيس التحميل…', 0.24, 0);
    final loaded = <double>[];
    var dlDone = false;
    final probeTask = () async {
      while (!dlDone && !_stop) {
        final ms = await _probe();
        if (ms != null) loaded.add(ms);
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }();

    final dl = await _downloadPhase(dlSeconds, dlBudget, (live, frac) {
      onProgress('بيقيس التحميل…', 0.24 + 0.44 * frac, live);
    });
    dlDone = true;
    await probeTask;

    onProgress('بيقيس الرفع…', 0.72, 0);
    final ul = await _uploadPhase(upSeconds, upBudget, (live, frac) {
      onProgress('بيقيس الرفع…', 0.72 + 0.24 * frac, live);
    });

    final ping = _median(idle);
    final jitter = _meanAbsDiff(idle);
    final loadedMed = _median(loaded);
    final delta = (loadedMed != null && ping != null) ? math.max(0.0, loadedMed - ping) : null;
    final capped = dl[0] >= (dlBudget * 0.98).round();

    return RunResult(
      at: DateTime.now().millisecondsSinceEpoch,
      mode: mode,
      label: '',
      down: dl[1],
      up: ul[1],
      ping: ping,
      jitter: jitter,
      loaded: loadedMed,
      delta: delta,
      failed: failed,
      probes: probes,
      bytes: bytesDown + bytesUp,
      capped: capped,
    );
  }

  /// بترجّع [totalBytes, mbps]
  Future<List<double>> _downloadPhase(
      int seconds, int budget, void Function(double live, double fraction) onProgress) async {
    final sw = Stopwatch()..start();
    final samples = <List<int>>[]; // [ms, cumulativeBytes]
    var total = 0;
    var over = false;
    final deadline = seconds * 1000;
    const chunk = 4 << 20;
    const streams = 4;

    double instant() {
      if (samples.length < 2) return 0;
      final last = samples.last;
      final cutoff = last[0] - 400;
      var prev = 0;
      for (final s in samples) {
        if (s[0] <= cutoff) {
          prev = s[1];
        } else {
          break;
        }
      }
      final dt = (last[0] - cutoff).clamp(1, 100000);
      return ((last[1] - prev) * 8) / (dt / 1000) / 1e6;
    }

    Future<void> worker() async {
      while (!_stop && !over && sw.elapsedMilliseconds < deadline && total < budget) {
        try {
          final req = http.Request(
              'GET', Uri.parse('$kCf/__down?bytes=$chunk&t=${DateTime.now().microsecondsSinceEpoch}'));
          final resp = await _client.send(req);
          if (resp.statusCode != 200) {
            failed++;
            return;
          }
          await for (final c in resp.stream) {
            total += c.length;
            bytesDown += c.length;
            samples.add([sw.elapsedMilliseconds, total]);
            onProgress(instant(), (total / budget).clamp(0.0, 1.0));
            if (total >= budget || sw.elapsedMilliseconds >= deadline) {
              over = true;
              break;
            }
          }
        } catch (_) {
          if (!over && !_stop) failed++;
          return;
        }
      }
    }

    await Future.wait(List.generate(streams, (_) => worker()));
    final elapsed = sw.elapsedMilliseconds;
    onProgress(0, 1);

    // متوسط على آخر 70% من المدة (بنستبعد فترة التسخين)
    if (samples.isEmpty || elapsed < 150) return [total.toDouble(), 0];
    final cut = (elapsed * 0.3).round();
    var atCut = 0;
    for (final s in samples) {
      if (s[0] <= cut) {
        atCut = s[1];
      } else {
        break;
      }
    }
    final bytes = total - atCut;
    final ms = elapsed - cut;
    final mbps = ms <= 0 || bytes <= 0 ? (total * 8 / (elapsed / 1000) / 1e6) : (bytes * 8 / (ms / 1000) / 1e6);
    return [total.toDouble(), mbps];
  }

  /// بترجّع [totalBytes, mbps]
  Future<List<double>> _uploadPhase(
      int seconds, int budget, void Function(double live, double fraction) onProgress) async {
    final sw = Stopwatch()..start();
    var total = 0;
    final deadline = seconds * 1000;
    const size = 1 << 20;
    const streams = 3;

    Future<void> worker() async {
      while (!_stop && sw.elapsedMilliseconds < deadline && total < budget) {
        try {
          final r = await _client.post(
            Uri.parse('$kCf/__up'),
            headers: {'Content-Type': 'text/plain'},
            body: Uint8List(size),
          );
          if (r.statusCode != 200) {
            failed++;
            return;
          }
          total += size;
          bytesUp += size;
          final ms = math.max(1, sw.elapsedMilliseconds);
          onProgress((total * 8) / (ms / 1000) / 1e6, (total / budget).clamp(0.0, 1.0));
        } catch (_) {
          if (!_stop) failed++;
          return;
        }
      }
    }

    await Future.wait(List.generate(streams, (_) => worker()));
    final elapsed = math.max(1, sw.elapsedMilliseconds);
    onProgress(0, 1);
    return [total.toDouble(), (total * 8) / (elapsed / 1000) / 1e6];
  }
}

class MeasureTab extends StatefulWidget {
  const MeasureTab({super.key});
  @override
  State<MeasureTab> createState() => _MeasureTabState();
}

class _MeasureTabState extends State<MeasureTab> {
  final Engine _engine = Engine();
  bool _running = false;
  String _phase = 'جاهز للقياس';
  double _progress = 0;
  double _live = 0;
  RunResult? _result;
  final TextEditingController _label = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _start(String mode) async {
    if (_running) return;
    setState(() {
      _running = true;
      _result = null;
      _phase = 'بيبدأ…';
      _progress = 0;
      _live = 0;
    });
    try {
      final r = await _engine.run(mode, (phase, frac, live) {
        if (!mounted) return;
        setState(() {
          _phase = phase;
          _progress = frac;
          _live = live;
        });
      });
      if (!mounted) return;
      setState(() {
        _result = r;
        _phase = r.capped ? 'خلص — الرقم تقديري لأن القياس وقف عند سقف البيانات' : 'خلص — النتيجة تحت';
        _progress = 1;
        _live = r.down;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _phase = 'حصل خطأ في القياس: $e');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _saveRun() async {
    final r = _result;
    if (r == null) return;
    final existing = await Store.get('runs');
    final list = <Map<String, dynamic>>[];
    if (existing != null && existing.isNotEmpty) {
      final decoded = jsonDecode(existing);
      if (decoded is List) {
        for (final e in decoded) {
          if (e is Map) list.add(Map<String, dynamic>.from(e));
        }
      }
    }
    final label = _label.text.trim().isEmpty ? 'قياس ${list.length + 1}' : _label.text.trim();
    final copy = RunResult(
      at: r.at,
      mode: r.mode,
      label: label,
      down: r.down,
      up: r.up,
      ping: r.ping,
      jitter: r.jitter,
      loaded: r.loaded,
      delta: r.delta,
      failed: r.failed,
      probes: r.probes,
      bytes: r.bytes,
      capped: r.capped,
    );
    list.add(copy.toJson());
    await Store.set('runs', jsonEncode(list));
    runsRevision.value++;
    _label.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('اتحفظت: $label'), backgroundColor: C.card2),
    );
  }

  Widget _tile(String k, String v, String u) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.line),
          ),
          child: Column(
            children: [
              Text(k, style: const TextStyle(fontSize: 11, color: C.muted)),
              const SizedBox(height: 2),
              Text(v, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: C.txt)),
              Text(u, style: const TextStyle(fontSize: 10.5, color: C.muted)),
            ],
          ),
        ),
      );

  String _fmt(double? v, [int d = 1]) => v == null ? '—' : v.toStringAsFixed(d);

  List<Widget> _verdict(RunResult r) {
    final rows = <Widget>[];
    final grades = <Widget>[];
    String word(String kind, double? v) {
      if (v == null) return '—';
      if (kind == 'down') return v >= 100 ? 'ممتاز' : v >= 50 ? 'جيد' : v >= 20 ? 'مقبول' : 'ضعيف';
      if (kind == 'up') return v >= 20 ? 'ممتاز' : v >= 10 ? 'جيد' : v >= 5 ? 'مقبول' : 'ضعيف';
      if (kind == 'ping') return v <= 40 ? 'ممتاز' : v <= 80 ? 'جيد' : v <= 150 ? 'مقبول' : 'ضعيف';
      if (kind == 'jitter') return v <= 10 ? 'ممتاز' : v <= 30 ? 'جيد' : v <= 60 ? 'مقبول' : 'ضعيف';
      return v <= 30 ? 'ممتاز' : v <= 100 ? 'جيد' : v <= 200 ? 'مقبول' : 'ضعيف';
    }

    grades.add(Pill('التحميل: ${word('down', r.down)} · ${_fmt(r.down)} ميجابت'));
    grades.add(Pill('الرفع: ${word('up', r.up)} · ${_fmt(r.up)} ميجابت'));
    grades.add(Pill('الاستجابة: ${word('ping', r.ping)} · ${_fmt(r.ping, 0)} مللي'));
    grades.add(Pill('التذبذب: ${word('jitter', r.jitter)} · ${_fmt(r.jitter, 0)} مللي'));
    if (r.delta != null) {
      grades.add(Pill('تحت الحمل: ${word('bloat', r.delta)} · زيادة ${_fmt(r.delta, 0)} مللي'));
    }

    if (r.delta != null && r.delta! > 100) {
      rows.add(_finding('زمن الاستجابة بيطلع وقت التحميل (Bufferbloat)',
          'البنج كان ${_fmt(r.ping, 0)} مللي وهو مش بيعمل حاجة، و${_fmt(r.loaded, 0)} مللي وقت التحميل. الفرق مؤشر على ازدحام في الطابور، وممكن يتحسّن بتشغيل QoS أو تقليل التحميل المتزامن. المؤشر مش إثبات للسبب لوحده.'));
    }
    if (r.failed > 0) {
      rows.add(_finding('في طلبات قياس فشلت: ${r.failed} من ${r.probes + r.failed}',
          'دي طلبات HTTP فشلت، مش بالضرورة فقد باكيتس في الشبكة؛ ممكن السيرفر أو المتصفح قطع الطلب. لو الرقم اتكرر في قياسين ورا بعض، ابقى شوف الخط.'));
    }
    if (r.jitter != null && r.jitter! > 30) {
      rows.add(_finding('التذبذب عالي (${_fmt(r.jitter, 0)} مللي)',
          'يعني زمن الاستجابة مش ثابت، وده بيبان أكتر في المكالمات والألعاب. جرّب تقلل عدد الأجهزة اللي بتحمّل وقيس تاني.'));
    }
    if (r.down < 20) {
      rows.add(_finding('سرعة التحميل منخفضة (${_fmt(r.down)} ميجابت)',
          'قارن قياس جنب الراوتر بقياس في الأوضة البعيدة. لو الاتنين ضعيفين، شوف ضغط الاستخدام وأرقام الخط. لو القريب كويس، المشكلة تغطية أو تداخل.'));
    }
    if (r.up < 5) {
      rows.add(_finding('سرعة الرفع منخفضة (${_fmt(r.up)} ميجابت)',
          'بتأثر على المكالمات ورفع الملفات. جرّب تقيس تاني وقت ما مفيش رفع تاني شغال.'));
    }
    if (r.capped) {
      rows.add(_finding('القياس وقف عند سقف البيانات',
          'المرحلة خلصت بالسقف بدل ما تكمّل المدة كاملة، فالرقم تقديري وممكن يبقى أقل من قدرة الخط. جرّب «قياس كامل» أو قلل الاستخدام حواليك عشان رقم أدق.'));
    }
    if (rows.isEmpty) {
      rows.add(_finding('مفيش مشكلة واضحة في الأرقام دي',
          'جرّب تقيس في مكان تاني (جنب الراوتر / الأوضة البعيدة) وقارن، عشان تعرف لو فيه فرق تغطية.'));
    }

    return [
      Wrap(spacing: 6, runSpacing: 6, children: grades),
      const SizedBox(height: 10),
      ...rows,
    ];
  }

  Widget _finding(String title, String why) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1A2D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.txt)),
            const SizedBox(height: 3),
            Text(why, style: const TextStyle(fontSize: 12, color: C.muted, height: 1.65)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            children: [
              Text(
                _live >= 100 ? _live.toStringAsFixed(0) : _live.toStringAsFixed(1),
                style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800, color: C.accent, height: 1),
              ),
              const SizedBox(height: 2),
              const Text('ميجابت/ث', style: TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 10),
              Text(_phase, style: const TextStyle(fontSize: 13, color: C.muted)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF1B2740),
                  valueColor: const AlwaysStoppedAnimation<Color>(C.accent),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'استهلاك البيانات: ${((_result?.bytes ?? 0) / 1e6).toStringAsFixed(1)} ميجا',
                style: const TextStyle(fontSize: 12, color: C.muted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _running ? null : () => _start('quick'),
                      style: FilledButton.styleFrom(backgroundColor: C.accent, foregroundColor: const Color(0xFF04120C)),
                      child: const Text('قياس سريع'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _running ? null : () => _start('full'),
                      child: const Text('قياس كامل'),
                    ),
                  ),
                  if (_running) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _engine.stop(),
                        child: const Text('إيقاف'),
                      ),
                    ),
                  ],
                ],
              ),
              const Note('القياس من الموبايل لسيرفرات Cloudflare، فبيمثّل اللي بتوصلك فعلًا مش سرعة الراوتر لوحده.'),
            ],
          ),
        ),
        Row(children: [
          _tile('التحميل', _fmt(r?.down), 'ميجابت/ث'),
          const SizedBox(width: 8),
          _tile('الرفع', _fmt(r?.up), 'ميجابت/ث'),
          const SizedBox(width: 8),
          _tile('الاستجابة', _fmt(r?.ping, 0), 'مللي'),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _tile('التذبذب', _fmt(r?.jitter, 0), 'مللي'),
          const SizedBox(width: 8),
          _tile('طلبات فاشلة', r == null ? '—' : '${r.failed}', 'من ${r == null ? 0 : r.probes + r.failed}'),
          const SizedBox(width: 8),
          _tile('تحت الحمل', _fmt(r?.loaded, 0), r?.delta == null ? 'مللي' : 'زيادة ${_fmt(r!.delta, 0)}'),
        ]),
        const SizedBox(height: 12),
        if (r != null)
          AppCard(
            title: 'النتيجة والخطوات المقترحة',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ..._verdict(r),
                const SizedBox(height: 6),
                TextField(
                  controller: _label,
                  decoration: const InputDecoration(hintText: 'اسم القياس: قبل / بعد / جنب الراوتر'),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saveRun,
                    style: FilledButton.styleFrom(backgroundColor: C.accent, foregroundColor: const Color(0xFF04120C)),
                    child: const Text('احفظ النتيجة للمقارنة'),
                  ),
                ),
                const Note('القياس ده بيوصف الحالة مش سببها. غيّر حاجة واحدة في الراوتر، ارجع قيس، واحفظ النتيجتين عشان المقارنة تقولك التغيير فرّق ولا لأ.'),
              ],
            ),
          ),
      ],
    );
  }
}
