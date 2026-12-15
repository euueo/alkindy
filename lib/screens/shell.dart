import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home_tab.dart';
import 'leave_form_tab.dart';
import 'notifications_tab.dart';
import 'tickets_tab.dart';

class _TabDef {
  final String title, label;
  final IconData icon, activeIcon;
  final Widget page;
  final bool notif, tickets;
  _TabDef(this.title, this.label, this.icon, this.activeIcon, this.page,
      {this.notif = false, this.tickets = false});
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  late final List<_TabDef> _tabs;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    _tabs = [
      _TabDef('الرئيسية', 'الرئيسية', CupertinoIcons.house, CupertinoIcons.house_fill, const HomeTab()),
      _TabDef('الإشعارات', 'الإشعارات', CupertinoIcons.bell, CupertinoIcons.bell_fill,
          const NotificationsTab(), notif: true),
      if (!app.isTeacher)
        _TabDef('طلب إجازة', 'طلب إجازة', CupertinoIcons.calendar_badge_plus,
            CupertinoIcons.calendar_badge_plus, LeaveFormTab(onDone: () => _select(0))),
      _TabDef('مراسلة الإدارة', 'المراسلة', CupertinoIcons.chat_bubble_2,
          CupertinoIcons.chat_bubble_2_fill, const TicketsTab(), tickets: true),
    ];
  }

  void _select(int i) {
    final app = context.read<AppState>();
    if (_tabs[i].notif) {
      app.openNotifTab();
    } else {
      app.closeNotifTab();
    }
    setState(() => _i = i);
  }

  void _profile() {
    final app = context.read<AppState>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        decoration: const BoxDecoration(
            color: C.surface2, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 5,
                decoration:
                    BoxDecoration(color: C.border, borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 22),
            Container(
              width: 76,
              height: 76,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: (app.isTeacher ? C.blue : C.green).withAlpha(40), shape: BoxShape.circle),
              child: app.isTeacher
                  ? const Icon(CupertinoIcons.shield_fill, color: C.blue, size: 34)
                  : Text(app.displayName.isEmpty ? '؟' : app.displayName.substring(0, 1),
                      style: ts(32, w: FontWeight.w800, color: C.green)),
            ),
            const SizedBox(height: 14),
            Text(app.isTeacher ? 'الأستاذ ${app.teacherName}'.trim() : app.profile?.full ?? '',
                style: ts(19, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Directionality(
                textDirection: TextDirection.ltr,
                child: Text(app.email, style: ts(14, w: FontWeight.w500, color: C.sub))),
            const SizedBox(height: 4),
            Text(app.isTeacher ? 'حساب إداري' : 'حساب طالب',
                style: ts(13, w: FontWeight.w600, color: app.isTeacher ? C.blue : C.green)),
            const SizedBox(height: 22),
            AppCard(
              child: Row(children: [
                Text('إصدار التطبيق', style: ts(15, w: FontWeight.w500)),
                const Spacer(),
                Text(AppConfig.version, style: ts(15, color: C.sub)),
              ]),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'تسجيل الخروج',
              icon: CupertinoIcons.square_arrow_left,
              color: C.red,
              onTap: () async {
                Navigator.pop(c);
                final ok = await confirmDialog(context, 'تسجيل الخروج',
                    'هل تريد تسجيل الخروج من حسابك؟', confirm: 'خروج', destructive: true);
                if (ok && mounted) app.logout();
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(children: [
              Expanded(
                  child: Text(_tabs[_i].title, style: ts(30, w: FontWeight.w800))),
              RoundBtn(
                icon: app.isTeacher
                    ? CupertinoIcons.shield_fill
                    : CupertinoIcons.person_crop_circle_fill,
                color: app.isTeacher ? C.blue : C.text,
                onTap: _profile,
              ),
            ]),
          ),
        ),
        Expanded(
          child: IndexedStack(index: _i, children: [for (final t in _tabs) t.page]),
        ),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
            color: Color(0xFF101012),
            border: Border(top: BorderSide(color: C.border, width: 0.6))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (var k = 0; k < _tabs.length; k++)
                Expanded(
                  child: _NavItem(
                    def: _tabs[k],
                    selected: k == _i,
                    badge: _tabs[k].notif
                        ? (_i == k ? 0 : app.unreadNotifs)
                        : _tabs[k].tickets
                            ? app.unreadTickets
                            : 0,
                    onTap: () => _select(k),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.def, required this.selected, required this.badge, required this.onTap});
  final _TabDef def;
  final bool selected;
  final int badge;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = selected ? C.green : C.sub;
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Stack(clipBehavior: Clip.none, children: [
          Icon(selected ? def.activeIcon : def.icon, size: 26, color: c),
          if (badge > 0)
            Positioned(
              top: -4,
              right: -8,
              child: Container(
                constraints: const BoxConstraints(minWidth: 17),
                height: 17,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: C.red,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: const Color(0xFF101012), width: 1.5)),
                child: Text(badge > 9 ? '9+' : '$badge',
                    style: ts(10.5, w: FontWeight.w800)),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        Text(def.label, style: ts(10.5, color: c, w: selected ? FontWeight.w700 : FontWeight.w600)),
      ]),
    );
  }
}
