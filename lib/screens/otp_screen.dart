import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../services/email_otp.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

enum OtpMode { register, login }

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key, required this.email, required this.mode, this.devCode,
    this.first, this.second, this.third, this.gender,
  });
  final String email;
  final OtpMode mode;
  final String? devCode, first, second, third, gender;
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _ctl = TextEditingController();
  final _focus = FocusNode();
  Timer? _t;
  int _left = 60;
  bool _loading = false, _sending = false;
  String? _dev;

  @override
  void initState() {
    super.initState();
    _dev = widget.devCode;
    _startTimer();
  }

  void _startTimer() {
    _left = 60;
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left = _left > 0 ? _left - 1 : 0);
      if (_left == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      final d = await OtpService.send(widget.email, widget.first ?? '');
      if (!mounted) return;
      setState(() => _dev = d);
      _startTimer();
      toast(context, 'تم إرسال رمز جديد');
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّر الإرسال', errText(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify() async {
    if (_ctl.text.length != 6 || _loading) return;
    FocusScope.of(context).unfocus();
    final r = OtpService.verify(widget.email, _ctl.text);
    if (r != OtpResult.ok) {
      final msg = {
        OtpResult.wrong: 'الرمز غير صحيح، حاول مرة أخرى.',
        OtpResult.expired: 'انتهت صلاحية الرمز. اطلب رمزاً جديداً.',
        OtpResult.locked: 'تجاوزت عدد المحاولات. اطلب رمزاً جديداً.',
      }[r]!;
      _ctl.clear();
      setState(() {});
      showMsg(context, 'تعذّر التحقق', msg);
      return;
    }
    setState(() => _loading = true);
    try {
      final app = context.read<AppState>();
      if (widget.mode == OtpMode.register) {
        await app.registerStudent(widget.first!, widget.second!, widget.third!,
            widget.gender ?? '', widget.email);
      } else {
        await app.loginStudent(widget.email);
      }
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (!mounted) return;
      await showMsg(context, 'تعذّرت العملية', errText(e));
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final txt = _ctl.text;
    return AuthScaffold(
      showAdmin: false,
      showBack: true,
      child: Column(children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(color: C.green.withAlpha(36), shape: BoxShape.circle),
          child: const Icon(CupertinoIcons.mail_solid, color: C.green, size: 40),
        ),
        const SizedBox(height: 22),
        Text('رمز التحقق', style: ts(28, w: FontWeight.w800)),
        const SizedBox(height: 10),
        Text('أرسلنا رمزاً من 6 أرقام إلى', style: ts(15, w: FontWeight.w500, color: C.sub)),
        const SizedBox(height: 4),
        Directionality(
            textDirection: TextDirection.ltr,
            child: Text(widget.email, style: ts(15, color: C.text))),
        const SizedBox(height: 28),
        if (_dev != null) ...[
          AppCard(
            color: C.orange.withAlpha(28),
            child: Text(
                'وضع التجربة: خدمة البريد غير مضبوطة بعد.\nالرمز هو: $_dev',
                textAlign: TextAlign.center,
                style: ts(14, color: C.orange, height: 1.5)),
          ),
          const SizedBox(height: 20),
        ],
        Stack(children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 6; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 48,
                  height: 60,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: C.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: i == txt.length || (i == 5 && txt.length == 6) ? C.green : C.border,
                        width: i == txt.length ? 1.6 : 1),
                  ),
                  child: Text(i < txt.length ? txt[i] : '', style: ts(26, w: FontWeight.w800)),
                ),
            ]),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _ctl,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                onChanged: (v) {
                  setState(() {});
                  if (v.length == 6) _verify();
                },
                decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 26),
        PrimaryButton(
            label: 'تأكيد',
            loading: _loading,
            onTap: txt.length == 6 ? _verify : null),
        const SizedBox(height: 22),
        _left > 0
            ? Text('إعادة إرسال الرمز بعد $_left ث', style: ts(14, w: FontWeight.w500, color: C.sub))
            : GestureDetector(
                onTap: _sending ? null : _resend,
                child: Text('إعادة إرسال الرمز', style: ts(15.5, color: C.green)),
              ),
      ]),
    );
  }
}
