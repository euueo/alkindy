import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class FbException implements Exception {
  final String code;
  final String? detail;
  FbException(this.code, [this.detail]);
  @override
  String toString() => 'FbException($code)';
}

/// اتصال مباشر بـ Firebase عبر REST (بدون google-services.json)
class FirebaseRest {
  static final FirebaseRest instance = FirebaseRest._();
  FirebaseRest._();

  final http.Client _c = http.Client();
  static const _t = Duration(seconds: 20);

  String? idToken;
  String? refreshToken;
  String uid = '';
  DateTime _exp = DateTime.fromMillisecondsSinceEpoch(0);

  bool get signedIn => idToken != null;

  Future<Map<String, dynamic>> _identity(String op, Map<String, dynamic> body) async {
    final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:$op?key=${AppConfig.apiKey}');
    final r = await _c
        .post(uri,
            headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(_t);
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode != 200) {
      final m = (j is Map && j['error'] is Map ? j['error']['message'] : null)?.toString() ?? 'UNKNOWN';
      throw FbException(m.split(RegExp(r'[ :]')).first, m);
    }
    return Map<String, dynamic>.from(j);
  }

  void _apply(Map<String, dynamic> j) {
    idToken = j['idToken'].toString();
    refreshToken = j['refreshToken'].toString();
    uid = j['localId'].toString();
    final secs = int.tryParse(j['expiresIn'].toString()) ?? 3600;
    _exp = DateTime.now().add(Duration(seconds: secs - 90));
  }

  Future<String> signIn(String email, String password) async {
    _apply(await _identity('signInWithPassword',
        {'email': email, 'password': password, 'returnSecureToken': true}));
    return uid;
  }

  Future<String> signUp(String email, String password) async {
    _apply(await _identity('signUp',
        {'email': email, 'password': password, 'returnSecureToken': true}));
    return uid;
  }

  Future<void> restore(String refresh) async {
    refreshToken = refresh;
    await refresh_();
  }

  Future<void> refresh_() async {
    final r = await _c.post(
        Uri.parse('https://securetoken.googleapis.com/v1/token?key=${AppConfig.apiKey}'),
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken ?? ''
        }).timeout(_t);
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode != 200) {
      final m = (j is Map && j['error'] is Map ? j['error']['message'] : null)?.toString() ?? 'UNKNOWN';
      throw FbException(m.split(RegExp(r'[ :]')).first, m);
    }
    idToken = j['id_token'].toString();
    refreshToken = j['refresh_token'].toString();
    uid = j['user_id'].toString();
    final secs = int.tryParse(j['expires_in'].toString()) ?? 3600;
    _exp = DateTime.now().add(Duration(seconds: secs - 90));
  }

  void signOut() {
    idToken = null;
    refreshToken = null;
    uid = '';
  }

  Future<String?> _token() async {
    if (idToken == null) return null;
    if (DateTime.now().isAfter(_exp)) await refresh_();
    return idToken;
  }

  Future<dynamic> _db(String method, String path,
      {dynamic body, bool auth = true}) async {
    final params = <String, String>{};
    if (auth) {
      final t = await _token();
      if (t != null) params['auth'] = t;
    }
    final seg = path.split('/').map(Uri.encodeComponent).join('/');
    final uri = Uri.parse('${AppConfig.dbUrl}/$seg.json')
        .replace(queryParameters: params.isEmpty ? null : params);
    final req = http.Request(method, uri);
    req.headers['Content-Type'] = 'application/json';
    if (body != null) req.bodyBytes = utf8.encode(jsonEncode(body));
    final res = await http.Response.fromStream(await _c.send(req).timeout(_t));
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw FbException('PERMISSION_DENIED');
    }
    if (res.statusCode != 200) throw FbException('HTTP_${res.statusCode}');
    final txt = utf8.decode(res.bodyBytes);
    if (txt.isEmpty || txt == 'null') return null;
    return jsonDecode(txt);
  }

  Future<dynamic> get(String path, {bool auth = true}) => _db('GET', path, auth: auth);
  Future<void> put(String path, dynamic data) => _db('PUT', path, body: data);
  Future<void> patch(String path, Map<String, dynamic> data) => _db('PATCH', path, body: data);
}
