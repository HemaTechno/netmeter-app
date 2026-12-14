import 'package:flutter_test/flutter_test.dart';
import 'package:netmeter/audit.dart';

void main() {
  test('بيقرأ أرقام صفحة الحالة بصيغة الجدول', () {
    const text = '''
Device Information
Firmware Version: 0.9.1 0.1 v009c.0 Build 200715
                          Upstream      Downstream
Current Rate (Kbps)         4295          24687
Max Rate (Kbps)             5194          31280
SNR Margin (dB)             9.6           12.1
Line Attenuation (dB)       14.2          18.7
Channel: 6
Wireless Clients: 4
''';
    final s = parseRouterText(text);
    expect(s.syncDown, 24.7);
    expect(s.syncUp, 4.3);
    expect(s.snr, 12.1);
    expect(s.attenuation, 18.7);
    expect(s.attainable, 31.3);
    expect(s.clients, 4);
    expect(s.channel, 6);
    expect(s.firmware, '0.9.1');
  });

  test('بيقرأ الصيغة المكتوبة في سطر', () {
    final s = parseRouterText('Downstream 24.5 Mbps Upstream 4.2 Mbps SNR 7 dB Attenuation 42 dB Channel 3 Clients 9');
    expect(s.syncDown, 24.5);
    expect(s.snr, 7);
    expect(s.clients, 9);
    expect(s.channel, 3);
    final f = statsFindings(s).map((e) => e[0]).toList();
    expect(f.any((x) => x.contains('هامش الضوضاء')), true);
    expect(f.any((x) => x.contains('توهين')), true);
  });

  test('مايخمّنش لو النص مفيهوش أرقام', () {
    final s = parseRouterText('hello world');
    expect(s.isEmpty, true);
  });
}
