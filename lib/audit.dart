import 'dart:convert';

import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';

class AuditItem {
  final String id;
  final String area;
  final String title;
  final String where;
  final String good;
  final String why;
  final String effect; // strong | medium | low | none

  const AuditItem(this.id, this.area, this.title, this.where, this.good, this.why, this.effect);
}

const List<Map<String, String>> kAreas = [
  {'id': 'wifi', 'label': 'الواي فاي'},
  {'id': 'line', 'label': 'الخط والإنترنت'},
  {'id': 'net', 'label': 'الأجهزة والاستخدام'},
  {'id': 'sec', 'label': 'الأمان'},
  {'id': 'maint', 'label': 'الصيانة'},
];

const List<AuditItem> kAudit = [
  AuditItem('channel', 'wifi', 'قناة الواي فاي', 'Advanced > Wireless > Wireless Settings',
      '1 أو 6 أو 11 (أو Auto لو الراوتر بيلاقي قناة أهدى)',
      'القنوات دي مش متداخلة. لو على قناة وسطانية أو زحمة، التداخل بيقلل السرعة والثبات.', 'strong'),
  AuditItem('width', 'wifi', 'عرض القناة', 'Advanced > Wireless > Wireless Settings',
      '20 MHz لو المكان فيه شبكات كتير، أو 40/Auto لو المكان فاضي',
      'عرض أكبر = سرعة نظرية أعلى لكن تداخل أكتر وضعف في المدى. في العمارة المكتظة 20 أنضف.', 'medium'),
  AuditItem('power', 'wifi', 'قوة الإرسال', 'Advanced > Wireless > Wireless Settings', 'High (الافتراضي)',
      'لو مخفّضة، المدى بيقل فبيبان كأن السرعة ضعيفة في الأوض البعيدة.', 'medium'),
  AuditItem('mode', 'wifi', 'وضع الواي فاي (Mode)', 'Advanced > Wireless > Wireless Settings', '802.11bgn mixed',
      'الشركة بتوصي بالمختلط. وضع n-only ممكن يمنع أجهزة قديمة، ومش بيزوّد السرعة الفعلية.', 'low'),
  AuditItem('security', 'wifi', 'تشفير الواي فاي', 'Advanced > Wireless > Wireless Settings', 'WPA/WPA2 Personal',
      'WEP أو None بيسهّل الدخول على شبكتك، وده بيأثر على الاستخدام مش على سرعة الخط.', 'none'),
  AuditItem('wps', 'wifi', 'WPS', 'Advanced > Wireless > WPS', 'مقفول لو مش بتستخدمه',
      'WPS بيسهّل الاتصال لكنه أضعف أمنيًا. مش بيأثر على السرعة.', 'none'),
  AuditItem('dsl', 'line', 'نوع التعديل وإعدادات الخط (DSL / VLAN)', 'Advanced > Network > Internet',
      'زي ما المزوّد ظبّطه (ما تغيّرهاش من نفسك)',
      'غلطة هنا بتقطع النت. لو الخط عليه مشكلة، الأرقام بتبان في إحصائيات الخط مش في الإعداد.', 'strong'),
  AuditItem('linestats', 'line', 'أرقام جودة الخط (SNR / التوهين / السرعة المتاحة)',
      'Advanced > Status أو صفحة إحصائيات الخط (لو موجودة في نسختك)',
      'SNR مريح (غالبًا ٦ dB أو أكتر) وسرعتك قريبة من السرعة المتاحة',
      'دي اللي بتقولك البطء جاي من الخط نفسه ولا من الواي فاي. من غيرها أي حكم على الخط يبقى تخمين.', 'strong'),
  AuditItem('devices', 'net', 'عدد الأجهزة اللي بتستخدم النت في نفس الوقت', 'Advanced > Status',
      'أقل من اللي خطك يستحمله', 'التحميل والتحديثات في الخلفية بتاكل من نفس الخط، فبتقل سرعة كل الأجهزة.', 'strong'),
  AuditItem('bwctrl', 'net', 'التحكم في السرعة (Bandwidth Control)', 'Advanced > Bandwidth Control',
      'مفعّل لو فيه جهاز بيسحب الخط', 'بيضمن لكل جهاز نصيبه، فبيمنع جهاز واحد يخنق الباقي.', 'medium'),
  AuditItem('placement', 'net', 'مكان الراوتر نفسه', 'مش إعداد — مكان',
      'مرتفع، مكشوف، بعيد عن الحيطة السميكة والمعادن والميكروويف',
      'أقوى سبب لضعف الإشارة في الأوض البعيدة، ومفيش إعداد بيعوّضه.', 'strong'),
  AuditItem('upnp', 'sec', 'UPnP', 'Advanced > NAT Forwarding > UPnP', 'مقفول لو مش محتاجه (ألعاب/أجهزة بتطلبه)',
      'بيفتح بورتات تلقائيًا. مش بيأثر على السرعة.', 'none'),
  AuditItem('remote', 'sec', 'الإدارة عن بُعد (Remote Management)', 'Advanced > System Tools > Remote Management',
      'مقفول', 'بيسيب صفحة الراوتر مفتوحة من برّه. مش بيأثر على السرعة.', 'none'),
  AuditItem('localhttps', 'sec', 'الإدارة المحلية على HTTPS', 'Advanced > System Tools > Local Management', 'مفعّل',
      'بيمنع حد على نفس الشبكة يشوف الباسورد وهو ماشي. مش بيأثر على السرعة.', 'none'),
  AuditItem('snmp', 'sec', 'SNMP', 'Advanced > System Tools > SNMP Settings',
      'مقفول إلا لو إنت عارف إنك محتاجه',
      'وكيل SNMP مقفول افتراضيًا وله community string. تفعيله بيوسّع سطح الهجوم.', 'none'),
  AuditItem('cwmp', 'sec', 'CWMP / TR-069', 'Advanced > System Tools > CWMP Settings',
      'سيبها زي ما المزوّد ظبّطها', 'ده مسار إدارة المزوّد. تغييره ممكن يقطع دعمهم.', 'none'),
  AuditItem('firmware', 'maint', 'سوفت وير الراوتر', 'Advanced > System Tools > Firmware Upgrade',
      'آخر نسخة من موقع TP-Link الرسمي للموديل',
      'تحديثات بتحل مشاكل استقرار وأداء، بس مش مضمون إنها تزوّد السرعة.', 'medium'),
];

String effectText(String e) {
  switch (e) {
    case 'strong':
      return 'متوقع يفرق في السرعة أو الثبات — قِسه قبل وبعد';
    case 'medium':
      return 'ممكن يفرق — قِسه قبل وبعد';
    case 'low':
      return 'فرق بسيط أو مفيش — قِسه لو حابب';
    default:
      return 'مش بيأثر على السرعة (أمان أو تنظيم)';
  }
}

/// بيتغيّر لما أرقام جديدة تتقرأ من صفحة الراوتر.
final ValueNotifier<int> statsRevision = ValueNotifier<int>(0);

/// أرقام صفحة الراوتر بعد التحليل. أي رقم مش موجود بيبقى null.
class RouterStats {
  double? snr;
  double? attenuation;
  double? syncDown;
  double? syncUp;
  double? attainable;
  int? clients;
  int? channel;
  String? firmware;
  String raw = '';

  bool get isEmpty =>
      snr == null &&
      attenuation == null &&
      syncDown == null &&
      syncUp == null &&
      attainable == null &&
      clients == null &&
      channel == null &&
      firmware == null;

  Map<String, dynamic> toJson() => {
        'snr': snr,
        'attenuation': attenuation,
        'syncDown': syncDown,
        'syncUp': syncUp,
        'attainable': attainable,
        'clients': clients,
        'channel': channel,
        'firmware': firmware,
        'raw': raw,
      };

  static RouterStats fromJson(Map<String, dynamic> m) {
    final s = RouterStats();
    s.snr = (m['snr'] as num?)?.toDouble();
    s.attenuation = (m['attenuation'] as num?)?.toDouble();
    s.syncDown = (m['syncDown'] as num?)?.toDouble();
    s.syncUp = (m['syncUp'] as num?)?.toDouble();
    s.attainable = (m['attainable'] as num?)?.toDouble();
    s.clients = (m['clients'] as num?)?.toInt();
    s.channel = (m['channel'] as num?)?.toInt();
    s.firmware = m['firmware'] as String?;
    s.raw = (m['raw'] as String?) ?? '';
    return s;
  }
}

double? _num(String? s) {
  if (s == null) return null;
  final v = double.tryParse(s.replaceAll(',', '.').trim());
  return v;
}

double? _rate(String numStr, String unit) {
  final v = double.tryParse(numStr.replaceAll(',', '').trim());
  if (v == null) return null;
  final u = unit.toLowerCase();
  final mbps = (u.startsWith('k')) ? v / 1000 : v;
  return (mbps * 10).roundToDouble() / 10;
}

/// نفس قواعد التحليل اللي اتجرّبت على نص صفحة حالة TP-Link.
RouterStats parseRouterText(String text) {
  final t = text.replaceAll('\u00a0', ' ');
  final s = RouterStats()..raw = text.length > 4000 ? text.substring(0, 4000) : text;

  List<String?>? pair(RegExp re) {
    final m = re.firstMatch(t);
    if (m == null) return null;
    return [m.group(1), m.groupCount >= 2 ? m.group(2) : null];
  }

  final snr = pair(RegExp(
      r'SNR\s*(?:Margin)?\s*\(?\s*dB\s*\)?[^\d\-\n]{0,32}(-?\d+(?:\.\d+)?)(?:\s+(-?\d+(?:\.\d+)?))?',
      caseSensitive: false));
  if (snr != null) s.snr = _num(snr[1]) ?? _num(snr[0]);

  final att = pair(RegExp(r'Attenuation\s*\(?\s*dB\s*\)?[^\d\n]{0,32}(\d+(?:\.\d+)?)(?:\s+(\d+(?:\.\d+)?))?',
      caseSensitive: false));
  if (att != null) {
    s.attenuation = _num(att[1]) ?? _num(att[0]);
  } else {
    final m = RegExp(r'Attenuation[^\d\n]{0,16}(\d+(?:\.\d+)?)\s*dB', caseSensitive: false).firstMatch(t);
    if (m != null) s.attenuation = _num(m.group(1));
  }

  final cur = RegExp(r'Current\s*Rate\s*\(?\s*(Kbps|Mbps)\s*\)?[^\d\n]{0,32}([\d,.]+)(?:\s+([\d,.]+))?',
      caseSensitive: false).firstMatch(t);
  if (cur != null) {
    final unit = cur.group(1) ?? 'Kbps';
    s.syncUp = _rate(cur.group(2) ?? '', unit);
    if (cur.group(3) != null) s.syncDown = _rate(cur.group(3)!, unit);
  }

  final mx = RegExp(r'Max(?:imum)?\s*Rate\s*\(?\s*(Kbps|Mbps)\s*\)?[^\d\n]{0,32}([\d,.]+)(?:\s+([\d,.]+))?',
      caseSensitive: false).firstMatch(t);
  if (mx != null) {
    final unit = mx.group(1) ?? 'Kbps';
    s.attainable = _rate((mx.group(3) ?? mx.group(2))!, unit);
  }

  if (s.syncDown == null) {
    final m = RegExp(r'Downstream[^\d\n]{0,24}([\d,.]+)\s*(Kbps|Mbps|kb/s|mb/s)', caseSensitive: false).firstMatch(t);
    if (m != null) s.syncDown = _rate(m.group(1)!, m.group(2)!);
  }
  if (s.syncUp == null) {
    final m = RegExp(r'Upstream[^\d\n]{0,24}([\d,.]+)\s*(Kbps|Mbps|kb/s|mb/s)', caseSensitive: false).firstMatch(t);
    if (m != null) s.syncUp = _rate(m.group(1)!, m.group(2)!);
  }
  if (s.attainable == null) {
    final m = RegExp(r'(?:Attainable|Max(?:imum)?\s*(?:Rate|Speed))[^\d\n]{0,24}([\d,.]+)\s*(Kbps|Mbps)',
            caseSensitive: false)
        .firstMatch(t);
    if (m != null) s.attainable = _rate(m.group(1)!, m.group(2)!);
  }
  if (s.snr == null) {
    final m = RegExp(r'(?:SNR|Noise\s*Margin)[^\d\-\n]{0,16}(-?\d+(?:\.\d+)?)\s*dB', caseSensitive: false).firstMatch(t);
    if (m != null) s.snr = _num(m.group(1));
  }

  var cl = RegExp(r'(?:clients?|devices?|hosts?)[^\d\n]{0,10}(\d+)', caseSensitive: false).firstMatch(t);
  cl ??= RegExp(r'(\d+)\s*(?:clients?|devices?|hosts?)', caseSensitive: false).firstMatch(t);
  if (cl != null) s.clients = int.tryParse(cl.group(1)!);

  final ch = RegExp(r'channel[^\d\n]{0,14}(\d{1,2})\b', caseSensitive: false).firstMatch(t);
  if (ch != null) s.channel = int.tryParse(ch.group(1)!);

  final fw = RegExp(r'(?:firmware|software)\s*version[^\w\n]{0,6}([\w.\-]+)', caseSensitive: false).firstMatch(t);
  if (fw != null) s.firmware = fw.group(1);

  return s;
}

List<List<String>> statsFindings(RouterStats s) {
  final out = <List<String>>[];
  String f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  if (s.snr != null) {
    if (s.snr! < 6) {
      out.add(['هامش الضوضاء منخفض (${f(s.snr!)} dB)',
        'ده معناه إن الخط على الحد، فالقَطعات وتغيّر السرعة وارد. راجع الخط مع المزوّد قبل ما تلعب في إعدادات الواي فاي.']);
    } else if (s.snr! < 10) {
      out.add(['هامش الضوضاء على الحد (${f(s.snr!)} dB)', 'مقبول بس مش مريح. لو الأرقام بتتغير كتير، المشكلة في الخط مش في الراوتر.']);
    } else {
      out.add(['هامش الضوضاء كويس (${f(s.snr!)} dB)', 'الخط مستقر من الناحية دي، فلو فيه بطء يبقى سببه حاجة تانية.']);
    }
  }
  if (s.attenuation != null && s.attenuation! > 40) {
    out.add(['توهين عالي (${f(s.attenuation!)} dB)',
      'كل ما التوهين يزيد السرعة المتاحة بتقل. سببه غالبًا المسافة من الكابينة، ومش بيتحل من إعدادات الراوتر.']);
  }
  if (s.syncDown != null) {
    out.add(['سرعة التزامن الفعلية ${f(s.syncDown!)} ميجابت', 'دي سرعة الرابط بين الراوتر والخط، مش سرعة الواي فاي ولا سرعة باقتك.']);
  }
  if (s.attainable != null && s.syncDown != null && s.attainable! > s.syncDown! * 1.25) {
    out.add(['الخط شايل أكتر من سرعتك الحالية',
      'المتاح ${f(s.attainable!)} مقابل المتزامن ${f(s.syncDown!)} ميجابت — مؤشر إن الحد ممكن يكون من الباقة أو ضبط المزوّد، مش من جودة الخط.']);
  }
  if (s.clients != null && s.clients! >= 8) {
    out.add(['عدد الأجهزة المتصلة ${s.clients}', 'عدد كبير بيقسّم السرعة بينهم، وممكن يبان كأن الخط ضعيف.']);
  }
  if (s.channel != null && ![1, 6, 11].contains(s.channel)) {
    out.add(['القناة الحالية ${s.channel} مش من 1/6/11', 'مؤشر على تداخل محتمل مع شبكات الجيران. جرّب 1 أو 6 أو 11 وقيس.']);
  }
  if (s.firmware != null) {
    out.add(['إصدار السوفت وير ${s.firmware}', 'قارنه بأحدث نسخة على صفحة TP-Link الرسمية للموديل.']);
  }
  return out;
}

class AuditTab extends StatefulWidget {
  const AuditTab({super.key});
  @override
  State<AuditTab> createState() => _AuditTabState();
}

class _AuditTabState extends State<AuditTab> {
  final Map<String, String> _state = {};
  RouterStats? _stats;
  final TextEditingController _paste = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    statsRevision.addListener(_load);
  }

  Future<void> _load() async {
    final raw = await Store.get('audit');
    if (raw != null && raw.isNotEmpty) {
      final m = jsonDecode(raw);
      if (m is Map) {
        m.forEach((k, v) => _state[k.toString()] = v.toString());
      }
    }
    final statsRaw = await Store.get('router_stats');
    if (statsRaw != null && statsRaw.isNotEmpty) {
      final m = jsonDecode(statsRaw);
      if (m is Map) _stats = RouterStats.fromJson(Map<String, dynamic>.from(m));
    }
    final routerRaw = await Store.get('router_raw');
    if (routerRaw != null && routerRaw.trim().isNotEmpty) {
      final parsed = parseRouterText(routerRaw);
      if (!parsed.isEmpty) {
        _stats = parsed;
        await Store.set('router_stats', jsonEncode(parsed.toJson()));
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _set(String id, String v) async {
    if (_state[id] == v) {
      _state.remove(id);
    } else {
      _state[id] = v;
    }
    await Store.set('audit', jsonEncode(_state));
    setState(() {});
  }

  Future<void> _parsePaste() async {
    final parsed = parseRouterText(_paste.text);
    if (parsed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('مالقيتش أرقام معروفة في النص ده. جرّب تنسخ الجزء اللي فيه Downstream و SNR و Attenuation.'),
        backgroundColor: C.card2,
      ));
      return;
    }
    _stats = parsed;
    await Store.set('router_stats', jsonEncode(parsed.toJson()));
    setState(() {});
  }

  String _summary(RouterStats s) {
    final bits = <String>[];
    if (s.syncDown != null) bits.add('تحميل ${s.syncDown} ميجابت');
    if (s.syncUp != null) bits.add('رفع ${s.syncUp} ميجابت');
    if (s.snr != null) bits.add('SNR ${s.snr} dB');
    if (s.attenuation != null) bits.add('توهين ${s.attenuation} dB');
    if (s.attainable != null) bits.add('متاح ${s.attainable} ميجابت');
    if (s.clients != null) bits.add('${s.clients} جهاز');
    if (s.channel != null) bits.add('قناة ${s.channel}');
    if (s.firmware != null) bits.add('سوفت وير ${s.firmware}');
    return bits.join(' · ');
  }

  @override
  void dispose() {
    statsRevision.removeListener(_load);
    _paste.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          title: 'فحص الإعدادات',
          child: Text(
            'زي ما الدكتور بيفحص كل حاجة: بنمر على الإعدادات اللي بتفرق فعلًا، وكل بند تقول حالته، والتقرير بيطلعلك الترتيب وأثره المتوقع. البنود اللي أثرها على السرعة مش معروف بنقولها صريحة.',
            style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.7),
          ),
        ),
        AppCard(
          title: 'أرقام من الراوتر نفسه',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'من جوه صفحة الراوتر اضغط «اقرأ أرقام الخط»، أو انسخ نص صفحة الحالة والصقه هنا. من غير الأرقام دي أي حكم على الخط يبقى تخمين.',
                style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.7),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _paste,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Downstream 24.5 Mbps  SNR 12 dB  Attenuation 18 dB'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _parsePaste,
                    style: FilledButton.styleFrom(backgroundColor: C.accent, foregroundColor: const Color(0xFF04120C)),
                    child: const Text('حلّل الأرقام'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    _stats = null;
                    _paste.clear();
                    await Store.remove('router_stats');
                    await Store.remove('router_raw');
                    setState(() {});
                  },
                  child: const Text('امسح'),
                ),
              ]),
              Note(_stats == null || _stats!.isEmpty ? 'لسه مفيش أرقام.' : 'اللي عندنا دلوقتي: ${_summary(_stats!)}'),
            ],
          ),
        ),
        _report(),
        ...kAreas.map((a) {
          final items = kAudit.where((i) => i.area == a['id']).toList();
          return AppCard(
            title: a['label'],
            child: Column(
              children: items.map((i) => _itemTile(i)).toList(),
            ),
          );
        }),
      ],
    );
  }

  Widget _itemTile(AuditItem i) {
    final v = _state[i.id];
    Color border = C.line;
    if (v == 'ok') border = const Color(0xFF1E5C3C);
    if (v == 'fix') border = const Color(0xFF7A5A18);
    if (v == 'unknown') border = const Color(0xFF27476E);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1A2D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(i.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: C.txt)),
            ),
            Pill(
              i.effect == 'none'
                  ? 'أمان'
                  : i.effect == 'strong'
                      ? 'مهم'
                      : i.effect == 'medium'
                          ? 'متوسط'
                          : 'بسيط',
              bg: i.effect == 'strong' ? const Color(0xFF3A2A10) : const Color(0xFF152A45),
              fg: i.effect == 'strong' ? const Color(0xFFFFD28A) : const Color(0xFFA8D4FF),
            ),
          ]),
          const SizedBox(height: 4),
          Mono(i.where),
          const SizedBox(height: 4),
          Text('المفروض: ${i.good}', style: const TextStyle(fontSize: 12.5, color: Color(0xFFA8D4FF), height: 1.6)),
          Text(i.why, style: const TextStyle(fontSize: 12, color: C.muted, height: 1.65)),
          const SizedBox(height: 3),
          Text(effectText(i.effect), style: const TextStyle(fontSize: 11, color: Color(0xFF8FB6E8))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _seg(i.id, 'ok', 'سليم', const Color(0xFF123524), const Color(0xFF7EF0B6))),
            const SizedBox(width: 6),
            Expanded(child: _seg(i.id, 'fix', 'محتاج تغيير', const Color(0xFF3A2A10), const Color(0xFFFFD28A))),
            const SizedBox(width: 6),
            Expanded(child: _seg(i.id, 'unknown', 'مش متأكد', const Color(0xFF152A45), const Color(0xFFA8D4FF))),
          ]),
        ],
      ),
    );
  }

  Widget _seg(String id, String v, String label, Color onBg, Color onFg) {
    final on = _state[id] == v;
    return InkWell(
      onTap: () => _set(id, v),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? onBg : const Color(0xFF0C1526),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? onFg.withValues(alpha: 0.4) : C.line),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 12, color: on ? onFg : C.muted, fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
      ),
    );
  }

  Widget _report() {
    if (_state.isEmpty && (_stats == null || _stats!.isEmpty)) {
      return AppCard(
        title: 'التقرير',
        child: Text('لسه مفيش إجابات. ابدأ من تحت: كل بند اختار حالته، والتقرير هيتكوّن هنا.',
            style: const TextStyle(fontSize: 12.5, color: C.muted)),
      );
    }
    final fix = kAudit.where((i) => _state[i.id] == 'fix').toList();
    final unknown = kAudit.where((i) => _state[i.id] == 'unknown').toList();
    const rank = {'strong': 0, 'medium': 1, 'low': 2, 'none': 3};
    final speedFixes = fix.where((i) => i.effect != 'none').toList()
      ..sort((a, b) => rank[a.effect]!.compareTo(rank[b.effect]!));
    final secFixes = fix.where((i) => i.effect == 'none').toList();

    final strongFix = fix.where((i) => i.effect == 'strong').length;
    final mediumFix = fix.where((i) => i.effect == 'medium').length;
    var score = 100 - strongFix * 22 - mediumFix * 8 - (fix.length - strongFix - mediumFix) * 2;
    if (score < 0) score = 0;
    if (score > 100) score = 100;

    final sf = _stats == null ? <List<String>>[] : statsFindings(_stats!);

    return AppCard(
      title: 'التقرير',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('$score', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: C.accent, height: 1)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('حالة الإعدادات من ${_state.length} بند اتفحص',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.txt)),
                  Text(
                    '${strongFix > 0 ? '$strongFix بند مهم محتاج تغيير' : 'مفيش بنود مهمة محتاجة تغيير'}'
                    '${mediumFix > 0 ? ' · $mediumFix بند متوسط' : ''}'
                    '${unknown.isNotEmpty ? ' · ${unknown.length} لسه مش متأكد منهم' : ''}',
                    style: const TextStyle(fontSize: 12, color: C.muted),
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 10),
          if (sf.isEmpty)
            const Note('لسه مفيش أرقام من الراوتر. من غيرها أي حكم على الخط يبقى تخمين — افتح صفحة الراوتر من التطبيق واضغط «اقرأ أرقام الخط».')
          else ...[
            const SectionTitle('أرقام من الراوتر'),
            ...sf.map((f) => _finding(f[0], f[1])),
          ],
          if (speedFixes.isNotEmpty) ...[
            const SectionTitle('ابدأ بالترتيب ده'),
            ...speedFixes.asMap().entries.map((e) => _finding('${e.key + 1}. ${e.value.title}',
                '${e.value.good}\nليه: ${e.value.why}\n${effectText(e.value.effect)}')),
          ] else
            const Note('مفيش بند سرعة محتاج تغيير في اللي جاوبته.'),
          if (secFixes.isNotEmpty) ...[
            const SectionTitle('أمان (مش بيزوّد السرعة)'),
            ...secFixes.map((i) => _finding(i.title, i.why)),
          ],
          if (unknown.isNotEmpty) ...[
            const SectionTitle('محتاجة تتأكد منها'),
            Text(unknown.map((i) => i.title).join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
          ],
          const Note('الترتيب ده مبني على أثر الإعداد على السرعة أو الثبات، مش على وعد بزيادة معيّنة. التغيير اللي بيثبت إنه فرّق هو اللي القياس قبل/بعد يوريه.'),
        ],
      ),
    );
  }

  Widget _finding(String title, String why) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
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
}
