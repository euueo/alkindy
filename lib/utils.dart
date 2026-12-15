import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'services/firebase_rest.dart';

const kMonths = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
  'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول'
];

final _emailRe = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$');
bool validEmail(String s) => _emailRe.hasMatch(s.trim());
String emailKey(String e) => e.trim().toLowerCase().replaceAll('.', ',');

String derivedPassword(String email) {
  final bytes = sha256
      .convert(utf8.encode('alkindy|${email.trim().toLowerCase()}|${AppConfig.authSecret}'))
      .bytes;
  return base64UrlEncode(bytes).replaceAll('=', '');
}

String newId() {
  final r = Random.secure();
  return '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}${r.nextInt(46656).toRadixString(36).padLeft(3, '0')}';
}

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

String _p2(int n) => n.toString().padLeft(2, '0');
String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_p2(d.month)}-${_p2(d.day)}';
DateTime parseIso(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String fmtDate(DateTime d) => '${d.day} ${kMonths[d.month - 1]} ${d.year}';
String fmtIso(String s) {
  try {
    return fmtDate(parseIso(s));
  } catch (_) {
    return s;
  }
}

String fmtTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${_p2(d.hour)}:${_p2(d.minute)}';
}

String fmtDateTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}/${_p2(d.month)}/${_p2(d.day)}  ${_p2(d.hour)}:${_p2(d.minute)}';
}

String _plural(int n, String one, String two, String few, String many) {
  if (n == 1) return one;
  if (n == 2) return two;
  if (n >= 3 && n <= 10) return '$n $few';
  return '$n $many';
}

String timeAgo(int ms) {
  final diff = DateTime.now().millisecondsSinceEpoch - ms;
  final m = diff ~/ 60000;
  if (m < 1) return 'الآن';
  if (m < 60) return 'منذ ${_plural(m, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')}';
  final h = m ~/ 60;
  if (h < 24) return 'منذ ${_plural(h, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')}';
  final d = h ~/ 24;
  if (d < 7) return 'منذ ${_plural(d, 'يوم', 'يومين', 'أيام', 'يوماً')}';
  return fmtDate(DateTime.fromMillisecondsSinceEpoch(ms));
}

String daysLabel(int n) => _plural(n, 'يوم واحد', 'يومان', 'أيام', 'يوماً');

String errText(Object e) {
  if (e is FbException) {
    switch (e.code) {
      case 'EMAIL_EXISTS':
        return 'هذا البريد مستخدم لحساب آخر.';
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'INVALID_PASSWORD':
      case 'EMAIL_NOT_FOUND':
        return 'بيانات الدخول غير صحيحة.';
      case 'NOT_TEACHER':
        return 'هذا الحساب لا يملك صلاحية الإدارة.';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'محاولات كثيرة، حاول مجدداً بعد قليل.';
      case 'OPERATION_NOT_ALLOWED':
        return 'فعّل تسجيل الدخول بالبريد وكلمة المرور من Firebase Authentication.';
      case 'USER_DISABLED':
        return 'تم تعطيل هذا الحساب.';
      case 'PERMISSION_DENIED':
        return 'لا تملك الصلاحية. تأكد من نشر قواعد قاعدة البيانات (database.rules.json).';
      case 'NO_PROFILE':
        return 'لم يتم العثور على بيانات الحساب.';
      case 'MAIL_NOT_CONFIGURED':
        return 'خدمة البريد غير مضبوطة بعد (EmailJS).';
      case 'MAIL_FAILED':
        return 'تعذّر إرسال البريد. تحقق من إعدادات EmailJS.\n${e.detail ?? ''}';
    }
    return 'حدث خطأ (${e.code}).';
  }
  if (e is SocketException || e is TimeoutException || e is http.ClientException) {
    return 'تعذّر الاتصال بالخادم. تحقق من اتصال الإنترنت.';
  }
  return 'حدث خطأ غير متوقع.';
}
