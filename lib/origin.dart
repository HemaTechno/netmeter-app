/// فحص أصل الصفحة (origin) قبل أي تعامل مع بيانات الدخول.
///
/// قاعدة صارمة: البيانات بتتستخدم بس لو الصفحة الحالية هي نفس عنوان الراوتر
/// اللي المستخدم ظبّطه، وعلى HTTP، وعلى نفس البورت. أي انتقال لموقع تاني
/// (حتى لو اسمه شبه الاسم) بيوقف كل حاجة.
library;

/// هل العنوان ده هو أصل الراوتر المضبوط؟
bool isConfiguredRouterOrigin(Uri uri, String configuredHost) {
  if (configuredHost.trim().isEmpty) return false;
  final host = configuredHost.trim().toLowerCase();
  if (uri.scheme.toLowerCase() != 'http') return false;
  if (uri.host.toLowerCase() != host) return false;
  final port = uri.hasPort ? uri.port : 80;
  return port == 80 || port == 8080;
}

/// عنوان صفحة الراوتر من العنوان المضبوط.
Uri routerUri(String configuredHost, {String path = '/'}) {
  final host = configuredHost.trim().isEmpty ? '192.168.1.1' : configuredHost.trim();
  return Uri(scheme: 'http', host: host, port: null, path: path);
}

/// تحذير صريح إن الصفحة على HTTP.
const String plainHttpWarning =
    'صفحة الراوتر بتتفتح على HTTP مش HTTPS، وده معناه إن أي حد على نفس الشبكة يقدر يشوف اللي بيتبعت. '
    'متسجّلش دخول وإنت على شبكة مش موثوقة، والأفضل إنك تدخل من جهازك وإنت في بيتك.';

/// سبب إيقاف تعبئة الدخول في النسخة دي.
const String autofillPausedNote =
    'تعبئة الدخول متوقفة في النسخة دي. البيانات بتتخزن على الجهاز بس، ومش بتتكتب في أي صفحة لحد ما نتأكد إن الصفحة المفتوحة هي صفحة راوترك بالظبط.';
