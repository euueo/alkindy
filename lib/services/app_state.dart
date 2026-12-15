import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import 'firebase_rest.dart';

enum Role { none, student, teacher }

class AppState extends ChangeNotifier {
  final fb = FirebaseRest.instance;
  SharedPreferences? _p;

  bool ready = false;
  bool seenOnboarding = false;
  Role role = Role.none;
  String uid = '';
  String email = '';
  UserProfile? profile;
  String teacherName = '';

  List<LeaveRequest> leaves = [];
  List<Ticket> tickets = [];
  List<AppNotification> notifs = [];

  Timer? _timer;
  bool _busy = false;
  String _sig = '';
  int _seenNotif = 0, _prevSeenNotif = 0;
  bool notifTabOpen = false;
  Map<String, int> _seenTickets = {};

  bool get loggedIn => role != Role.none;
  bool get isTeacher => role == Role.teacher;
  String get roleKey => isTeacher ? 'teacher' : 'student';
  String get displayName =>
      isTeacher ? (teacherName.isEmpty ? 'الإدارة' : teacherName) : (profile?.first ?? '');

  // ------------------------------------------------------------ boot
  Future<void> boot() async {
    final started = DateTime.now();
    for (final w in [FontWeight.w500, FontWeight.w600, FontWeight.w700, FontWeight.w800]) {
      ts(14, w: w);
    }
    _p = await SharedPreferences.getInstance();
    seenOnboarding = _p!.getBool('onb') ?? false;
    try {
      final s = _p!.getString('session');
      if (s != null) await _restore(Map<String, dynamic>.from(jsonDecode(s)));
    } catch (_) {
      await _clearSession();
    }
    try {
      await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 3));
    } catch (_) {}
    final left = const Duration(milliseconds: 2000) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future.delayed(left);
    ready = true;
    notifyListeners();
    if (loggedIn) startPolling();
  }

  Future<void> _restore(Map<String, dynamic> s) async {
    final r = s['role'] == 'teacher' ? Role.teacher : Role.student;
    uid = s['uid'] ?? '';
    email = s['email'] ?? '';
    if (r == Role.student && s['profile'] is Map) {
      profile = UserProfile.fromMap(s['profile']);
    }
    teacherName = s['teacherName'] ?? '';
    fb.refreshToken = s['refresh'];
    role = r;
    _loadSeen();
    try {
      await fb.restore(s['refresh']);
      uid = fb.uid;
      if (r == Role.teacher) {
        final t = await fb.get('teachers/$uid');
        if (t == null || t == false) throw FbException('NOT_TEACHER');
      }
    } on FbException catch (e) {
      if (e.code == 'PERMISSION_DENIED' || e.code.startsWith('HTTP_')) return;
      role = Role.none;
      rethrow;
    } catch (_) {
      // لا يوجد إنترنت: نبقي الجلسة المحفوظة
    }
  }

  Future<void> _saveSession() async {
    await _p?.setString(
        'session',
        jsonEncode({
          'uid': uid, 'email': email, 'role': roleKey, 'refresh': fb.refreshToken,
          'teacherName': teacherName, 'profile': profile?.toMap(),
        }));
  }

  Future<void> _clearSession() async {
    await _p?.remove('session');
    role = Role.none;
    fb.signOut();
  }

  void _loadSeen() {
    _seenNotif = _p?.getInt('seen_n_$uid') ?? 0;
    _prevSeenNotif = _seenNotif;
    try {
      final m = jsonDecode(_p?.getString('seen_t_$uid') ?? '{}') as Map;
      _seenTickets = m.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    } catch (_) {
      _seenTickets = {};
    }
  }

  void finishOnboarding() {
    seenOnboarding = true;
    _p?.setBool('onb', true);
    notifyListeners();
  }

  // ------------------------------------------------------------ auth
  Future<bool> emailExists(String em) async =>
      (await fb.get('emails/${emailKey(em)}', auth: false)) != null;

  Future<void> registerStudent(String first, String second, String third,
      String gender, String em) async {
    em = em.trim().toLowerCase();
    final pw = derivedPassword(em);
    String id;
    try {
      id = await fb.signUp(em, pw);
    } on FbException catch (e) {
      if (e.code != 'EMAIL_EXISTS') rethrow;
      id = await fb.signIn(em, pw);
      if (await fb.get('users/$id') != null) throw FbException('EMAIL_EXISTS');
    }
    final prof = UserProfile(first, second, third, gender, em);
    await fb.put('users/$id', prof.toMap());
    await fb.put('emails/${emailKey(em)}', id);
    _enter(Role.student, id, em, prof: prof);
  }

  Future<void> loginStudent(String em) async {
    em = em.trim().toLowerCase();
    final id = await fb.signIn(em, derivedPassword(em));
    final m = await fb.get('users/$id');
    if (m is! Map) {
      fb.signOut();
      throw FbException('NO_PROFILE');
    }
    _enter(Role.student, id, em, prof: UserProfile.fromMap(m));
  }

  Future<void> loginTeacher(String em, String password) async {
    final id = await fb.signIn(em.trim(), password);
    final t = await fb.get('teachers/$id');
    if (t == null || t == false) {
      fb.signOut();
      throw FbException('NOT_TEACHER');
    }
    teacherName = t is Map ? (t['name'] ?? '').toString() : '';
    _enter(Role.teacher, id, em.trim().toLowerCase());
  }

  void _enter(Role r, String id, String em, {UserProfile? prof}) {
    role = r;
    uid = id;
    email = em;
    profile = prof;
    leaves = [];
    tickets = [];
    notifs = [];
    _sig = '';
    _loadSeen();
    _saveSession();
    notifyListeners();
    startPolling();
    refresh();
  }

  Future<void> logout() async {
    _timer?.cancel();
    await _clearSession();
    profile = null;
    teacherName = '';
    uid = '';
    email = '';
    leaves = [];
    tickets = [];
    notifs = [];
    notifTabOpen = false;
    notifyListeners();
  }

  // ------------------------------------------------------------ data
  void startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => refresh());
  }

  Future<void> refresh() async {
    if (!loggedIn || _busy) return;
    _busy = true;
    try {
      final List<dynamic> r;
      if (isTeacher) {
        r = await Future.wait<dynamic>(
            [fb.get('leaves'), fb.get('tickets'), fb.get('teacherNotifications')]);
      } else {
        r = await Future.wait<dynamic>([
          fb.get('leaves/$uid'), fb.get('tickets/$uid'), fb.get('notifications/$uid')
        ]);
      }
      final sig = jsonEncode(r);
      if (sig == _sig) return;
      _sig = sig;
      leaves = _leavesFrom(r[0]);
      tickets = _ticketsFrom(r[1]);
      notifs = _notifsFrom(r[2]);
      if (notifTabOpen && notifs.isNotEmpty) _markSeenNow();
      notifyListeners();
    } catch (_) {
    } finally {
      _busy = false;
    }
  }

  List<LeaveRequest> _leavesFrom(dynamic tree) {
    final out = <LeaveRequest>[];
    void user(String u, dynamic m) {
      if (m is Map) {
        m.forEach((id, v) {
          if (v is Map) out.add(LeaveRequest.fromMap(u, id.toString(), v));
        });
      }
    }

    if (tree is Map) {
      if (isTeacher) {
        tree.forEach((u, m) => user(u.toString(), m));
      } else {
        user(uid, tree);
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  List<Ticket> _ticketsFrom(dynamic tree) {
    final out = <Ticket>[];
    void user(String u, dynamic m) {
      if (m is Map) {
        m.forEach((id, v) {
          if (v is Map) out.add(Ticket.fromMap(u, id.toString(), v));
        });
      }
    }

    if (tree is Map) {
      if (isTeacher) {
        tree.forEach((u, m) => user(u.toString(), m));
      } else {
        user(uid, tree);
      }
    }
    out.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return out;
  }

  List<AppNotification> _notifsFrom(dynamic tree) {
    final out = <AppNotification>[];
    if (tree is Map) {
      tree.forEach((id, v) {
        if (v is Map) out.add(AppNotification.fromMap(id.toString(), v));
      });
    }
    out.sort((a, b) => b.ts.compareTo(a.ts));
    return out;
  }

  LeaveRequest? leave(String u, String id) {
    for (final l in leaves) {
      if (l.uid == u && l.id == id) return l;
    }
    return null;
  }

  Ticket? ticket(String u, String id) {
    for (final t in tickets) {
      if (t.uid == u && t.id == id) return t;
    }
    return null;
  }

  List<LeaveRequest> get pendingLeaves => leaves.where((l) => l.isPending).toList();
  List<Ticket> get openTickets => tickets.where((t) => t.isOpen).toList();

  // ------------------------------------------------------------ unread
  int get unreadNotifs => notifs.where((n) => n.ts > _seenNotif).length;
  bool isNewNotif(AppNotification n) => n.ts > _prevSeenNotif;

  void _markSeenNow() {
    if (notifs.isEmpty) return;
    final m = notifs.first.ts;
    if (m > _seenNotif) {
      _seenNotif = m;
      _p?.setInt('seen_n_$uid', _seenNotif);
    }
  }

  void openNotifTab() {
    notifTabOpen = true;
    _prevSeenNotif = _seenNotif;
    _markSeenNow();
    notifyListeners();
  }

  void closeNotifTab() => notifTabOpen = false;

  bool ticketUnread(Ticket t) =>
      t.lastSender.isNotEmpty &&
      t.lastSender != roleKey &&
      t.updatedAt > (_seenTickets[t.id] ?? 0);

  int get unreadTickets => tickets.where(ticketUnread).length;

  void markTicketSeen(Ticket t) {
    if ((_seenTickets[t.id] ?? 0) >= t.updatedAt) return;
    _seenTickets[t.id] = t.updatedAt;
    _p?.setString('seen_t_$uid', jsonEncode(_seenTickets));
    notifyListeners();
  }

  // ------------------------------------------------------------ leaves
  Future<void> submitLeave({
    required String first, required String second, required String third, required String fourth,
    required String grade, required String section,
    required DateTime from, required DateTime to, required String selfieB64,
  }) async {
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    final days = daysBetween(from, to) + 1;
    await fb.put('selfies/$uid/$id', selfieB64);
    await fb.put('leaves/$uid/$id', {
      'first': first, 'second': second, 'third': third, 'fourth': fourth,
      'grade': grade, 'section': section, 'from': isoDate(from), 'to': isoDate(to),
      'days': days, 'email': email, 'status': 'pending', 'createdAt': now,
    });
    await _notifyTeachers('طلب إجازة جديد',
        '$first $second $third $fourth — ${fmtDate(from)} إلى ${fmtDate(to)}', 'leave', uid, id);
    await refresh();
  }

  Future<void> decideLeave(LeaveRequest l, String status) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await fb.patch('leaves/${l.uid}/${l.id}',
        {'status': status, 'decidedAt': now, 'decidedBy': displayName});
    final text = {
          'approved': 'تمت الموافقة على طلب إجازتك',
          'rejected': 'تم رفض طلب إجازتك',
          'postponed': 'تم تأجيل البتّ في طلب إجازتك',
        }[status] ??
        'تم تحديث طلب إجازتك';
    await fb.put('notifications/${l.uid}/${newId()}', {
      'title': text,
      'body': 'من ${fmtIso(l.from)} إلى ${fmtIso(l.to)}',
      'type': 'leave', 'refUid': l.uid, 'refId': l.id, 'ts': now,
    });
    _sig = '';
    await refresh();
  }

  Future<String?> fetchSelfie(String u, String id) async {
    final v = await fb.get('selfies/$u/$id');
    return v is String ? v : null;
  }

  // ------------------------------------------------------------ tickets
  Future<void> _notifyTeachers(String title, String body, String type, String refUid, String refId) =>
      fb.put('teacherNotifications/${newId()}', {
        'title': title, 'body': body, 'type': type, 'refUid': refUid, 'refId': refId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });

  Future<void> _notifyStudent(String u, String title, String body, String refId) =>
      fb.put('notifications/$u/${newId()}', {
        'title': title, 'body': body, 'type': 'ticket', 'refUid': u, 'refId': refId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });

  Future<Ticket> createTicket({
    required String studentUid, required String studentName,
    required String subject, required String firstMessage,
  }) async {
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    final mine = roleKey;
    await fb.put('tickets/$studentUid/$id', {
      'studentName': studentName, 'subject': subject, 'status': 'open',
      'createdAt': now, 'updatedAt': now, 'lastMessage': firstMessage, 'lastSender': mine,
    });
    await fb.put('messages/$studentUid/$id/${newId()}',
        {'sender': mine, 'senderName': _senderName, 'text': firstMessage, 'ts': now});
    if (isTeacher) {
      await _notifyStudent(studentUid, 'رسالة جديدة من الإدارة', subject, id);
    } else {
      await _notifyTeachers('تذكرة جديدة', '$studentName — $subject', 'ticket', studentUid, id);
    }
    _sig = '';
    await refresh();
    return ticket(studentUid, id)!;
  }

  String get _senderName => isTeacher ? 'الأستاذ $displayName'.trim() : displayName;

  Future<List<ChatMessage>> fetchMessages(String u, String id) async {
    final r = await fb.get('messages/$u/$id');
    final out = <ChatMessage>[];
    if (r is Map) {
      r.forEach((k, v) {
        if (v is Map) out.add(ChatMessage.fromMap(k.toString(), v));
      });
    }
    out.sort((a, b) => a.ts.compareTo(b.ts));
    return out;
  }

  Future<void> sendMessage(Ticket t, String text) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await fb.put('messages/${t.uid}/${t.id}/${newId()}',
        {'sender': roleKey, 'senderName': _senderName, 'text': text, 'ts': now});
    await fb.patch('tickets/${t.uid}/${t.id}',
        {'lastMessage': text, 'lastSender': roleKey, 'updatedAt': now});
    if (t.lastSender != roleKey) {
      if (isTeacher) {
        await _notifyStudent(t.uid, 'رد جديد من الإدارة', t.subject, t.id);
      } else {
        await _notifyTeachers('رسالة جديدة', '${t.studentName} — ${t.subject}', 'ticket', t.uid, t.id);
      }
    }
    _sig = '';
    await refresh();
  }

  Future<void> setTicketStatus(Ticket t, String status) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await fb.patch('tickets/${t.uid}/${t.id}', {'status': status, 'updatedAt': now});
    if (isTeacher && (status == 'open' || status == 'closed')) {
      await _notifyStudent(t.uid,
          status == 'open' ? 'أُعيد فتح تذكرتك' : 'تم إغلاق تذكرتك', t.subject, t.id);
    }
    _sig = '';
    await refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
