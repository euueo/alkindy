import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../services/app_state.dart';
import '../services/pdf_builder.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class LeaveDetailScreen extends StatefulWidget {
  const LeaveDetailScreen({super.key, required this.uid, required this.id});
  final String uid, id;
  @override
  State<LeaveDetailScreen> createState() => _LeaveDetailScreenState();
}

class _LeaveDetailScreenState extends State<LeaveDetailScreen> {
  Uint8List? _pdf;
  bool _failed = false, _busy = false;
  int _ver = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final l = app.leave(widget.uid, widget.id);
    if (l == null) return;
    try {
      Uint8List? selfie;
      final s = await app.fetchSelfie(l.uid, l.id);
      if (s != null) selfie = base64Decode(s);
      final bytes = await buildLeavePdf(l, selfie);
      if (mounted) {
        setState(() {
          _pdf = bytes;
          _failed = false;
          _ver++;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _decide(LeaveRequest l, String status, String label) async {
    final ok = await confirmDialog(context, label, 'سيصل إشعار للطالب بالقرار. هل تريد المتابعة؟',
        confirm: label, destructive: status == 'rejected');
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.read<AppState>().decideLeave(l, status);
      await _load();
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّر التنفيذ', errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _contact(LeaveRequest l) async {
    final txt = await promptText(context, 'مراسلة الطالب', 'اكتب رسالتك للطالب');
    if (txt == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final t = await context.read<AppState>().createTicket(
            studentUid: l.uid,
            studentName: l.fullName,
            subject: 'بخصوص طلب الإجازة',
            firstMessage: txt,
          );
      if (!mounted) return;
      pushPage(context, ChatScreen(uid: t.uid, id: t.id));
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّر الإرسال', errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _btn(String label, Color c, IconData ic, VoidCallback? onTap) => Expanded(
        child: PrimaryButton(label: label, icon: ic, color: c, height: 48, onTap: _busy ? null : onTap),
      );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final l = app.leave(widget.uid, widget.id);
    return Scaffold(
      body: Column(children: [
        IosBar(
          title: 'طلب إجازة',
          subtitle: l == null ? null : StatusChip(l.status),
          trailing: _pdf == null
              ? null
              : RoundBtn(
                  icon: CupertinoIcons.arrow_down_doc_fill,
                  onTap: () => Printing.sharePdf(bytes: _pdf!, filename: 'alkindy-leave-${widget.id}.pdf'),
                ),
        ),
        Expanded(
          child: l == null
              ? const Center(child: CupertinoActivityIndicator())
              : _failed
                  ? EmptyState(
                      icon: CupertinoIcons.exclamationmark_triangle_fill,
                      title: 'تعذّر إنشاء الملف',
                      subtitle: 'تحقق من الاتصال بالإنترنت (يلزم لتحميل الخط) ثم أعد المحاولة.')
                  : _pdf == null
                      ? const Center(child: CupertinoActivityIndicator())
                      : PdfPreview(
                          key: ValueKey(_ver),
                          build: (_) async => _pdf!,
                          useActions: false,
                          canChangePageFormat: false,
                          canChangeOrientation: false,
                          canDebug: false,
                          allowPrinting: false,
                          allowSharing: false,
                          maxPageWidth: 700,
                          scrollViewDecoration: const BoxDecoration(color: C.bg),
                        ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
          decoration: const BoxDecoration(
              color: C.surface, border: Border(top: BorderSide(color: C.border, width: 0.6))),
          child: l == null
              ? const SizedBox.shrink()
              : app.isTeacher
                  ? Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(children: [
                        _btn('موافقة', C.green, CupertinoIcons.checkmark_alt,
                            l.status == 'approved' ? null : () => _decide(l, 'approved', 'موافقة')),
                        const SizedBox(width: 10),
                        _btn('رفض', C.red, CupertinoIcons.xmark,
                            l.status == 'rejected' ? null : () => _decide(l, 'rejected', 'رفض')),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        _btn('تأجيل الحكم', C.orange, CupertinoIcons.clock,
                            l.status == 'postponed' ? null : () => _decide(l, 'postponed', 'تأجيل الحكم')),
                        const SizedBox(width: 10),
                        _btn('التواصل مع الطالب', C.blue, CupertinoIcons.chat_bubble_2_fill,
                            () => _contact(l)),
                      ]),
                    ])
                  : PrimaryButton(
                      label: 'تنزيل PDF',
                      icon: CupertinoIcons.arrow_down_doc_fill,
                      height: 50,
                      onTap: _pdf == null
                          ? null
                          : () => Printing.sharePdf(
                              bytes: _pdf!, filename: 'alkindy-leave-${widget.id}.pdf'),
                    ),
        ),
      ]),
    );
  }
}
