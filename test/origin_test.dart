import 'package:flutter_test/flutter_test.dart';
import 'package:netmeter/origin.dart';

void main() {
  test('بيقبل عنوان الراوتر المضبوط على HTTP', () {
    expect(isConfiguredRouterOrigin(Uri.parse('http://192.168.1.1/'), '192.168.1.1'), true);
    expect(isConfiguredRouterOrigin(Uri.parse('http://192.168.1.1/login.html'), '192.168.1.1'), true);
    expect(isConfiguredRouterOrigin(Uri.parse('http://tplinkmodem.net/'), 'tplinkmodem.net'), true);
  });

  test('بيرفض أي موقع تاني حتى لو شبه الاسم', () {
    expect(isConfiguredRouterOrigin(Uri.parse('http://192.168.1.1.evil.com/'), '192.168.1.1'), false);
    expect(isConfiguredRouterOrigin(Uri.parse('http://evil.com/192.168.1.1'), '192.168.1.1'), false);
    expect(isConfiguredRouterOrigin(Uri.parse('http://192.168.1.10/'), '192.168.1.1'), false);
    expect(isConfiguredRouterOrigin(Uri.parse('https://192.168.1.1/'), '192.168.1.1'), false);
  });

  test('بيرفض HTTPS وبورت غريب', () {
    expect(isConfiguredRouterOrigin(Uri.parse('https://tplinkmodem.net/'), 'tplinkmodem.net'), false);
    expect(isConfiguredRouterOrigin(Uri.parse('http://192.168.1.1:9999/'), '192.168.1.1'), false);
  });

  test('بيرفض لو العنوان المضبوط فاضي', () {
    expect(isConfiguredRouterOrigin(Uri.parse('http://192.168.1.1/'), ''), false);
  });
}
