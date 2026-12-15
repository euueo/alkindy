import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class TicketsTab extends StatefulWidget {
  const TicketsTab({super.key});
  @override
  State<TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends State<TicketsTab> {
  int _f = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    var list = app.tickets;
    if (app.isTeacher) {
      if (_f == 0) list = list.where((t) => t.isOpen).toList();
      if (_f == 1) list = list.where((t) => !t.isOpen).toList();
    }
    return RefreshIndicator(
      color: C.green,
      backgroundColor: C.surface2,
      onRefresh: app.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (!app.isTeacher) ...[
            PrimaryButton(
              label: 'فتح تذكرة جديدة',
              icon: CupertinoIcons.add,
              onTap: () => pushPage(context, const NewTicketScreen()),
            ),
            const SizedBox(height: 18),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<int>(
                groupValue: _f,
                backgroundColor: C.surface2,
                thumbColor: C.green,
                children: {
                  0: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('مفتوحة', style: ts(14))),
                  1: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('السجل', style: ts(14))),
                  2: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('الكل', style: ts(14))),
                },
                onValueChanged: (v) => setState(() => _f = v ?? 0),
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (list.isEmpty)
            EmptyState(
                icon: CupertinoIcons.chat_bubble_2,
                title: 'لا توجد تذاكر',
                subtitle: app.isTeacher
                    ? 'لا توجد تذاكر في هذا القسم.'
                    : 'افتح تذكرة للتواصل مع إدارة المدرسة.'),
          for (final t in list)
            ActionTile(
              icon: CupertinoIcons.chat_bubble_2_fill,
              color: t.isOpen ? C.green : C.sub,
              title: t.subject,
              subtitle: app.isTeacher ? '${t.studentName} · ${t.lastMessage}' : t.lastMessage,
              dot: app.ticketUnread(t),
              trailing: Column(mainAxisSize: MainAxisSize.min, children: [
                StatusChip(t.status, teacher: app.isTeacher),
                const SizedBox(height: 6),
                Text(timeAgo(t.updatedAt), style: ts(11, w: FontWeight.w500, color: C.hint)),
              ]),
              onTap: () => pushPage(context, ChatScreen(uid: t.uid, id: t.id)),
            ),
        ],
      ),
    );
  }
}

class NewTicketScreen extends StatefulWidget {
  const NewTicketScreen({super.key, this.initialSubject = ''});
  final String initialSubject;
  @override
  State<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends State<NewTicketScreen> {
  late final _s = TextEditingController(text: widget.initialSubject);
  final _m = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _s.dispose();
    _m.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (_s.text.trim().length < 3 || _m.text.trim().isEmpty) {
      showMsg(context, 'بيانات ناقصة', 'اكتب عنوان التذكرة ونص رسالتك.');
      return;
    }
    setState(() => _loading = true);
    try {
      final app = context.read<AppState>();
      final t = await app.createTicket(
        studentUid: app.uid,
        studentName: app.profile?.full ?? '',
        subject: _s.text.trim(),
        firstMessage: _m.text.trim(),
      );
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pushReplacement(CupertinoPageRoute(builder: (_) => ChatScreen(uid: t.uid, id: t.id)));
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, 'تعذّر الإرسال', errText(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          const IosBar(title: 'تذكرة جديدة'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                AppField(controller: _s, hint: 'عنوان التذكرة', icon: CupertinoIcons.tag),
                const SizedBox(height: 12),
                AppField(
                    controller: _m,
                    hint: 'اكتب رسالتك للإدارة...',
                    minLines: 6,
                    maxLines: 10),
                const SizedBox(height: 22),
                PrimaryButton(
                    label: 'إرسال', icon: CupertinoIcons.paperplane_fill, loading: _loading, onTap: _send),
              ],
            ),
          ),
        ]),
      );
}
