import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.uid, required this.id});
  final String uid, id;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctl = TextEditingController();
  List<ChatMessage> _msgs = [];
  Timer? _t;
  bool _sending = false, _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 3), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final app = context.read<AppState>();
      final m = await app.fetchMessages(widget.uid, widget.id);
      if (!mounted) return;
      final t = app.ticket(widget.uid, widget.id);
      if (t != null) app.markTicketSeen(t);
      if (m.length != _msgs.length || !_loaded) {
        setState(() {
          _msgs = m;
          _loaded = true;
        });
      }
    } catch (_) {}
  }

  Future<void> _send(Ticket t) async {
    final txt = _ctl.text.trim();
    if (txt.isEmpty || _sending) return;
    setState(() => _sending = true);
    _ctl.clear();
    try {
      await context.read<AppState>().sendMessage(t, txt);
      await _load();
    } catch (e) {
      if (mounted) {
        _ctl.text = txt;
        showMsg(context, 'تعذّر الإرسال', errText(e));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _studentClose(Ticket t) async {
    final ok = await confirmDialog(context, 'إغلاق التذكرة',
        'ستُغلق التذكرة من جهتك وتبقى محفوظة كسجل لدى الإدارة.',
        confirm: 'إغلاق', destructive: true);
    if (!ok || !mounted) return;
    try {
      await context.read<AppState>().setTicketStatus(t, 'studentClosed');
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّر الإغلاق', errText(e));
    }
  }

  void _teacherMenu(Ticket t) {
    final app = context.read<AppState>();
    Future<void> set(String s) async {
      try {
        await app.setTicketStatus(t, s);
      } catch (e) {
        if (mounted) showMsg(context, 'تعذّر التنفيذ', errText(e));
      }
    }

    showCupertinoModalPopup<void>(
      context: context,
      builder: (c) => CupertinoActionSheet(
        title: const Text('التحكم بالتذكرة'),
        actions: [
          if (!t.isOpen)
            CupertinoActionSheetAction(
                onPressed: () { Navigator.pop(c); set('open'); },
                child: const Text('إعادة فتح التذكرة')),
          if (t.status != 'log')
            CupertinoActionSheetAction(
                onPressed: () { Navigator.pop(c); set('log'); },
                child: const Text('تحويلها إلى سجل (غير مغلقة تماماً)')),
          if (t.status != 'closed')
            CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () { Navigator.pop(c); set('closed'); },
                child: const Text('إغلاق نهائي')),
        ],
        cancelButton:
            CupertinoActionSheetAction(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
      ),
    );
  }

  Widget _bubble(ChatMessage m, bool mine) {
    final w = MediaQuery.of(context).size.width * 0.76;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: w),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: mine ? C.green : C.surface2,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomRight: Radius.circular(mine ? 5 : 18),
            bottomLeft: Radius.circular(mine ? 18 : 5),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!mine && m.senderName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(m.senderName, style: ts(12, w: FontWeight.w700, color: C.green)),
            ),
          Text(m.text, style: ts(15, w: FontWeight.w500, height: 1.45)),
          const SizedBox(height: 3),
          Text(fmtTime(m.ts),
              style: ts(10.5, w: FontWeight.w500, color: mine ? Colors.white70 : C.sub)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.ticket(widget.uid, widget.id);
    if (t == null) {
      return Scaffold(
          body: Column(children: [
        const IosBar(title: 'التذكرة'),
        const Expanded(child: Center(child: CupertinoActivityIndicator())),
      ]));
    }
    final mineKey = app.roleKey;
    final reversed = _msgs.reversed.toList();
    return Scaffold(
      body: Column(children: [
        IosBar(
          title: t.subject,
          subtitle: Row(mainAxisSize: MainAxisSize.min, children: [
            StatusChip(t.status, teacher: app.isTeacher),
            if (app.isTeacher) ...[
              const SizedBox(width: 8),
              Flexible(
                  child: Text(t.studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(12, w: FontWeight.w500, color: C.sub))),
            ],
          ]),
          trailing: app.isTeacher
              ? RoundBtn(icon: CupertinoIcons.ellipsis, onTap: () => _teacherMenu(t))
              : (t.isOpen
                  ? RoundBtn(
                      icon: CupertinoIcons.lock_fill, color: C.red, onTap: () => _studentClose(t))
                  : null),
        ),
        Expanded(
          child: !_loaded
              ? const Center(child: CupertinoActivityIndicator())
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: reversed.length,
                  itemBuilder: (_, i) => _bubble(reversed[i], reversed[i].sender == mineKey),
                ),
        ),
        if (t.isOpen)
          Container(
            padding: EdgeInsets.fromLTRB(14, 10, 14, 10 + MediaQuery.of(context).padding.bottom),
            decoration: const BoxDecoration(
                color: C.surface, border: Border(top: BorderSide(color: C.border, width: 0.6))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                      color: C.surface2,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: C.border)),
                  child: TextField(
                    controller: _ctl,
                    minLines: 1,
                    maxLines: 5,
                    cursorColor: C.green,
                    style: ts(15.5, w: FontWeight.w500),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      hintText: 'اكتب رسالة...',
                      hintStyle: ts(15.5, w: FontWeight.w500, color: C.hint),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Pressable(
                onTap: () => _send(t),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle),
                  child: _sending
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : const Icon(CupertinoIcons.arrow_up, color: Colors.white, size: 22),
                ),
              ),
            ]),
          )
        else
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
            color: C.surface,
            child: app.isTeacher
                ? PrimaryButton(
                    label: 'إعادة فتح التذكرة',
                    height: 48,
                    onTap: () => app.setTicketStatus(t, 'open'))
                : Text('هذه التذكرة مغلقة. يمكنك فتح تذكرة جديدة من قسم المراسلة.',
                    textAlign: TextAlign.center,
                    style: ts(13.5, w: FontWeight.w500, color: C.sub, height: 1.5)),
          ),
      ]),
    );
  }
}
