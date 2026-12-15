import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';
import 'leave_detail_screen.dart';

class NotificationsTab extends StatelessWidget {
  const NotificationsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return RefreshIndicator(
      color: C.green,
      backgroundColor: C.surface2,
      onRefresh: app.refresh,
      child: app.notifs.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                EmptyState(
                    icon: CupertinoIcons.bell_slash_fill,
                    title: 'لا توجد إشعارات',
                    subtitle: 'ستصلك هنا الإشعارات الخاصة بطلباتك ومراسلاتك.')
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              itemCount: app.notifs.length,
              itemBuilder: (_, i) {
                final n = app.notifs[i];
                final isLeave = n.type == 'leave';
                final isTicket = n.type == 'ticket';
                return ActionTile(
                  icon: isLeave
                      ? CupertinoIcons.doc_text_fill
                      : isTicket
                          ? CupertinoIcons.chat_bubble_2_fill
                          : CupertinoIcons.bell_fill,
                  color: isLeave ? C.blue : isTicket ? C.green : C.orange,
                  title: n.title,
                  subtitle: '${n.body}\n${timeAgo(n.ts)}',
                  dot: app.isNewNotif(n),
                  onTap: () {
                    if (isLeave) {
                      pushPage(context, LeaveDetailScreen(uid: n.refUid, id: n.refId));
                    } else if (isTicket) {
                      pushPage(context, ChatScreen(uid: n.refUid, id: n.refId));
                    }
                  },
                );
              },
            ),
    );
  }
}
