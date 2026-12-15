import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import '../widgets/date_sheet.dart';
import 'tickets_tab.dart';

class LeaveFormTab extends StatefulWidget {
  const LeaveFormTab({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<LeaveFormTab> createState() => _LeaveFormTabState();
}

class _LeaveFormTabState extends State<LeaveFormTab> {
  final _n = List.generate(4, (_) => TextEditingController());
  DateTime? _from, _to;
  Uint8List? _selfie;
  String? _grade, _section;
  bool _loading = false;

  static const grades = ['الرابع الإعدادي', 'الخامس الإعدادي', 'السادس الإعدادي'];
  static const sections = ['أ', 'ب', 'ج', 'د'];

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  void _prefill() {
    final p = context.read<AppState>().profile;
    if (p != null) {
      _n[0].text = p.first;
      _n[1].text = p.second;
      _n[2].text = p.third;
    }
  }

  @override
  void dispose() {
    for (final c in _n) {
      c.dispose();
    }
    super.dispose();
  }

  int get _days => (_from == null || _to == null) ? 0 : daysBetween(_from!, _to!) + 1;
  bool get _tooLong => _days > AppConfig.maxLeaveDays;

  Future<void> _pickDate(bool from) async {
    FocusScope.of(context).unfocus();
    final t = today();
    final min = from ? t : (_from ?? t);
    final init = (from ? _from : _to) ?? min;
    final r = await pickDate(context,
        initial: init.isBefore(min) ? min : init,
        min: min,
        max: DateTime(t.year + 1, t.month, t.day));
    if (r == null) return;
    setState(() {
      if (from) {
        _from = r;
        if (_to == null || _to!.isBefore(r)) _to = r;
      } else {
        _to = r;
      }
    });
  }

  Future<void> _takeSelfie() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.front,
          maxWidth: 480,
          maxHeight: 480,
          imageQuality: 60);
      if (x == null) return;
      final b = await x.readAsBytes();
      if (mounted) setState(() => _selfie = b);
    } catch (_) {
      if (mounted) showMsg(context, 'تعذّر فتح الكاميرا', 'تأكد من السماح للتطبيق باستخدام الكاميرا.');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final names = _n.map((c) => c.text.trim()).toList();
    String? err;
    if (names.any((e) => e.length < 2)) {
      err = 'يرجى كتابة الاسم الرباعي كاملاً.';
    } else if (_from == null || _to == null) {
      err = 'يرجى تحديد تاريخ بداية ونهاية الإجازة.';
    } else if (_tooLong) {
      err = 'الحد الأقصى للإجازة ${AppConfig.maxLeaveDays} أيام.';
    } else if (_selfie == null) {
      err = 'صورة السيلفي إجبارية لإثبات هوية الطالب.';
    } else if (_grade == null) {
      err = 'يرجى اختيار المرحلة الدراسية.';
    } else if (_section == null) {
      err = 'يرجى اختيار الشعبة.';
    }
    if (err != null) {
      showMsg(context, 'بيانات ناقصة', err);
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<AppState>().submitLeave(
            first: names[0], second: names[1], third: names[2], fourth: names[3],
            grade: _grade!, section: _section!, from: _from!, to: _to!,
            selfieB64: base64Encode(_selfie!),
          );
      if (!mounted) return;
      await showMsg(context, 'تم إرسال الطلب', 'وصل طلبك إلى الإدارة، وستصلك إشعارات بالقرار.');
      if (!mounted) return;
      setState(() {
        _from = null;
        _to = null;
        _selfie = null;
        _grade = null;
        _section = null;
        _n[3].clear();
      });
      widget.onDone();
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّر الإرسال', errText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _dateField(String label, DateTime? v, bool from) => Expanded(
        child: SelectField(
          hint: label,
          value: v == null ? null : fmtDate(v),
          onTap: () => _pickDate(from),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const labels = ['الاسم الأول', 'الاسم الثاني', 'الاسم الثالث', 'الاسم الرابع'];
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      children: [
        Text('املأ البيانات التالية لتقديم طلب إجازة مدرسية',
            style: ts(14, w: FontWeight.w500, color: C.sub)),
        const FieldLabel('الاسم الرباعي'),
        for (var i = 0; i < 4; i++) ...[
          AppField(
              controller: _n[i],
              hint: labels[i],
              icon: CupertinoIcons.person,
              action: TextInputAction.next),
          const SizedBox(height: 10),
        ],
        const FieldLabel('مدة الإجازة'),
        Row(children: [
          _dateField('من تاريخ', _from, true),
          const SizedBox(width: 10),
          _dateField('إلى تاريخ', _to, false),
        ]),
        if (_days > 0) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: (_tooLong ? C.red : C.green).withAlpha(30),
                borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Icon(_tooLong ? CupertinoIcons.exclamationmark_circle_fill : CupertinoIcons.clock_fill,
                  size: 18, color: _tooLong ? C.red : C.green),
              const SizedBox(width: 8),
              Text('المدة: ${daysLabel(_days)}',
                  style: ts(14, color: _tooLong ? C.red : C.green)),
            ]),
          ),
        ],
        if (_tooLong) ...[
          const SizedBox(height: 12),
          AppCard(
            color: C.orange.withAlpha(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  'الحد الأقصى للإجازة الاعتيادية ${AppConfig.maxLeaveDays} أيام. في الحالات القوية (وفاة قريب أو أحد أفراد العائلة أو مرض شديد) يجب التواصل مع إدارة المدرسة.',
                  style: ts(13.5, w: FontWeight.w500, color: C.orange, height: 1.55)),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'مراسلة الإدارة',
                icon: CupertinoIcons.chat_bubble_2_fill,
                color: C.orange,
                height: 46,
                onTap: () => pushPage(context,
                    const NewTicketScreen(initialSubject: 'طلب إجازة لأكثر من 7 أيام')),
              ),
            ]),
          ),
        ],
        const FieldLabel('صورة الطالب (إجباري)'),
        Pressable(
          onTap: _takeSelfie,
          child: AppCard(
            child: Row(children: [
              Container(
                width: 78,
                height: 78,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    color: C.surface2,
                    shape: BoxShape.circle,
                    border: Border.all(color: _selfie == null ? C.border : C.green, width: 2)),
                child: _selfie == null
                    ? const Icon(CupertinoIcons.camera_fill, color: C.sub, size: 30)
                    : Image.memory(_selfie!, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_selfie == null ? 'التقاط صورة سيلفي' : 'إعادة الالتقاط',
                      style: ts(16, w: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('لإثبات هوية الطالب. تُلتقط من الكاميرا مباشرة.',
                      style: ts(12.5, w: FontWeight.w500, color: C.sub, height: 1.4)),
                ]),
              ),
            ]),
          ),
        ),
        const FieldLabel('المرحلة الدراسية'),
        ChoiceTiles(
            options: grades,
            value: _grade,
            height: 62,
            onChanged: (v) => setState(() => _grade = v)),
        const FieldLabel('الشعبة'),
        ChoiceTiles(options: sections, value: _section, onChanged: (v) => setState(() => _section = v)),
        const SizedBox(height: 28),
        PrimaryButton(
            label: 'إرسال الطلب',
            icon: CupertinoIcons.paperplane_fill,
            loading: _loading,
            onTap: _tooLong ? null : _submit),
      ],
    );
  }
}
