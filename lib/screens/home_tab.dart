import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';
import 'leave_detail_screen.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  Widget _stat(String label, int n, Color c, IconData ic) => Expanded(
        child: AppCard(
          child: Row(children: [
            Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.withAlpha(40), shape: BoxShape.circle),
                child: Icon(ic, color: c, size: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$n', style: ts(22, w: FontWeight.w800)),
                Text(label, style: ts(12, w: FontWeight.w500, color: C.sub)),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final leaves = app.pendingLeaves;
    final tickets = app.isTeacher
        ? app.openTickets.where((t) => t.lastSender == 'student').toList()
        : app.openTickets;
    final empty = leaves.isEmpty && tickets.isEmpty;
    return RefreshIndicator(
      color: C.green,
      backgroundColor: C.surface2,
      onRefresh: app.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        children: [
          Text(
              app.isTeacher
                  ? 'مرحباً، ${app.displayName}'
                  : 'مرحباً، ${app.displayName}',
              style: ts(20, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(app.isTeacher ? 'لوحة إدارة إعدادية الكندي' : 'إعدادية الكندي للبنين',
              style: ts(14, w: FontWeight.w500, color: C.sub)),
          const SizedBox(height: 18),
          Row(children: [
            _stat('طلبات معلّقة', leaves.length, C.orange, CupertinoIcons.clock_fill),
            const SizedBox(width: 12),
            _stat('تذاكر مفتوحة', app.openTickets.length, C.green,
                CupertinoIcons.chat_bubble_2_fill),
          ]),
          const SizedBox(height: 26),
          Text('الإجراءات', style: ts(19, w: FontWeight.w800)),
          const SizedBox(height: 12),
          if (empty)
            const EmptyState(
                icon: CupertinoIcons.checkmark_seal_fill,
                title: 'لا توجد إجراءات معلّقة',
                subtitle: 'الطلبات التي لم تكتمل بعد ستظهر هنا.'),
          for (final l in leaves)
            ActionTile(
              icon: CupertinoIcons.doc_text_fill,
              color: l.status == 'postponed' ? C.blue : C.orange,
              title: app.isTeacher ? l.fullName : 'طلب إجازة',
              subtitle: '${fmtIso(l.from)} ← ${fmtIso(l.to)} · ${daysLabel(l.days)}',
              trailing: StatusChip(l.status),
              onTap: () => pushPage(context, LeaveDetailScreen(uid: l.uid, id: l.id)),
            ),
          for (final t in tickets)
            ActionTile(
              icon: CupertinoIcons.chat_bubble_2_fill,
              color: C.green,
              title: t.subject,
              subtitle: app.isTeacher ? '${t.studentName} · ${t.lastMessage}' : t.lastMessage,
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: (t.lastSender == app.roleKey ? C.sub : C.orange).withAlpha(36),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(
                    app.isTeacher
                        ? (t.lastSender == 'student' ? 'بانتظار ردك' : 'بانتظار الطالب')
                        : (t.lastSender == 'student' ? 'بانتظار الرد' : 'ردّت الإدارة'),
                    style: ts(12,
                        color: t.lastSender == app.roleKey ? C.sub : C.orange)),
              ),
              onTap: () => pushPage(context, ChatScreen(uid: t.uid, id: t.id)),
            ),
        ],
      ),
    );
  }
}
