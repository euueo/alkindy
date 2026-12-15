import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'firebase_rest.dart';

enum OtpResult { ok, wrong, expired, locked }

class OtpService {
  static String? _code;
  static String _email = '';
  static DateTime _exp = DateTime.fromMillisecondsSinceEpoch(0);
  static int _tries = 0;

  /// يرسل الرمز. يعيد الرمز فقط في وضع التجربة (إن لم تُضبط خدمة البريد).
  static Future<String?> send(String email, String name) async {
    final code = (100000 + Random.secure().nextInt(900000)).toString();
    String? dev;
    if (!AppConfig.mailConfigured) {
      if (!AppConfig.devShowCode) throw FbException('MAIL_NOT_CONFIGURED');
      dev = code;
    } else {
      final r = await http
          .post(Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'service_id': AppConfig.emailJsServiceId,
                'template_id': AppConfig.emailJsTemplateId,
                'user_id': AppConfig.emailJsPublicKey,
                'template_params': {
                  'to_email': email,
                  'to_name': name,
                  'code': code,
                  'app_name': AppConfig.appName,
                }
              }))
          .timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) throw FbException('MAIL_FAILED', r.body);
    }
    _code = code;
    _email = email.trim().toLowerCase();
    _exp = DateTime.now().add(const Duration(minutes: 10));
    _tries = 0;
    return dev;
  }

  static OtpResult verify(String email, String input) {
    if (_code == null || _email != email.trim().toLowerCase()) return OtpResult.expired;
    if (DateTime.now().isAfter(_exp)) return OtpResult.expired;
    if (_tries >= 5) return OtpResult.locked;
    if (input.trim() == _code) {
      _code = null;
      return OtpResult.ok;
    }
    _tries++;
    return OtpResult.wrong;
  }
}
