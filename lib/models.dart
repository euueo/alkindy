String _s(dynamic v) => v?.toString() ?? '';
int _i(dynamic v) => v is num ? v.toInt() : (int.tryParse(_s(v)) ?? 0);

class UserProfile {
  final String first, second, third, gender, email;
  UserProfile(this.first, this.second, this.third, this.gender, this.email);
  String get full => '$first $second $third';
  Map<String, dynamic> toMap() => {
        'first': first, 'second': second, 'third': third,
        'gender': gender, 'email': email,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      };
  factory UserProfile.fromMap(Map m) => UserProfile(_s(m['first']), _s(m['second']),
      _s(m['third']), _s(m['gender']), _s(m['email']));
}

class LeaveRequest {
  final String id, uid, first, second, third, fourth, grade, section, from, to, email, status, decidedBy;
  final int days, createdAt, decidedAt;
  LeaveRequest({
    required this.id, required this.uid, required this.first, required this.second,
    required this.third, required this.fourth, required this.grade, required this.section,
    required this.from, required this.to, required this.email, required this.status,
    required this.decidedBy, required this.days, required this.createdAt, required this.decidedAt,
  });
  String get fullName => [first, second, third, fourth].where((e) => e.isNotEmpty).join(' ');
  bool get isPending => status == 'pending' || status == 'postponed';
  factory LeaveRequest.fromMap(String uid, String id, Map m) => LeaveRequest(
        id: id, uid: uid, first: _s(m['first']), second: _s(m['second']),
        third: _s(m['third']), fourth: _s(m['fourth']), grade: _s(m['grade']),
        section: _s(m['section']), from: _s(m['from']), to: _s(m['to']),
        email: _s(m['email']), status: _s(m['status']), decidedBy: _s(m['decidedBy']),
        days: _i(m['days']), createdAt: _i(m['createdAt']), decidedAt: _i(m['decidedAt']),
      );
}

class Ticket {
  final String id, uid, studentName, subject, status, lastMessage, lastSender;
  final int createdAt, updatedAt;
  Ticket({
    required this.id, required this.uid, required this.studentName, required this.subject,
    required this.status, required this.lastMessage, required this.lastSender,
    required this.createdAt, required this.updatedAt,
  });
  bool get isOpen => status == 'open';
  factory Ticket.fromMap(String uid, String id, Map m) => Ticket(
        id: id, uid: uid, studentName: _s(m['studentName']), subject: _s(m['subject']),
        status: _s(m['status']), lastMessage: _s(m['lastMessage']),
        lastSender: _s(m['lastSender']), createdAt: _i(m['createdAt']), updatedAt: _i(m['updatedAt']),
      );
}

class ChatMessage {
  final String id, sender, senderName, text;
  final int ts;
  ChatMessage(this.id, this.sender, this.senderName, this.text, this.ts);
  factory ChatMessage.fromMap(String id, Map m) => ChatMessage(
      id, _s(m['sender']), _s(m['senderName']), _s(m['text']), _i(m['ts']));
}

class AppNotification {
  final String id, title, body, type, refUid, refId;
  final int ts;
  AppNotification(this.id, this.title, this.body, this.type, this.refUid, this.refId, this.ts);
  factory AppNotification.fromMap(String id, Map m) => AppNotification(
      id, _s(m['title']), _s(m['body']), _s(m['type']), _s(m['refUid']), _s(m['refId']), _i(m['ts']));
}
