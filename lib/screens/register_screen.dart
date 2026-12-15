import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../services/email_otp.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'login_screen.dart';
import 'otp_screen.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _a = TextEditingController(), _b = TextEditingController(), _c = TextEditingController();
  final _email = TextEditingController();
  String? _gender;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_a, _b, _c, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _go() async {
    FocusScope.of(context).unfocus();
    final names = [_a.text.trim(), _b.text.trim(), _c.text.trim()];
    final email = _email.text.trim().toLowerCase();
    if (names.any((n) => n.length < 2)) {
      showMsg(context, 'بيانات ناقصة', 'يرجى كتابة الاسم الأول والثاني والثالث.');
      return;
    }
    if (_gender == null) {
      showMsg(context, 'بيانات ناقصة', 'يرجى اختيار الجنس.');
      return;
    }
    if (!validEmail(email)) {
      showMsg(context, 'بريد غير صالح', 'يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    setState(() => _loading = true);
    try {
      final app = context.read<AppState>();
      if (await app.emailExists(email)) {
        if (!mounted) return;
        final go = await confirmDialog(context, 'البريد مستخدم',
            'هذا البريد الإلكتروني مستخدم لحساب آخر. اضغط على تسجيل الدخول.',
            confirm: 'تسجيل الدخول');
        if (go && mounted) Navigator.of(context).maybePop();
        return;
      }
      final dev = await OtpService.send(email, names[0]);
      if (!mounted) return;
      pushPage(
          context,
          OtpScreen(
            email: email,
            mode: OtpMode.register,
            devCode: dev,
            first: names[0],
            second: names[1],
            third: names[2],
            gender: _gender,
          ));
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّرت المتابعة', errText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        showBack: true,
        child: Column(children: [
          Image.asset('assets/icon/icon.png', width: 120, height: 120),
          const SizedBox(height: 6),
          Text('إنشاء حساب', style: ts(28, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('قم بملء البيانات التالية لإنشاء حساب جديد',
              style: ts(15, w: FontWeight.w500, color: C.sub)),
          const SizedBox(height: 26),
          AppField(controller: _a, hint: 'الاسم الأول', icon: CupertinoIcons.person, action: TextInputAction.next),
          const SizedBox(height: 12),
          AppField(controller: _b, hint: 'الاسم الثاني', icon: CupertinoIcons.person, action: TextInputAction.next),
          const SizedBox(height: 12),
          AppField(controller: _c, hint: 'الاسم الثالث', icon: CupertinoIcons.person, action: TextInputAction.next),
          const SizedBox(height: 12),
          SelectField(
            hint: 'الجنس',
            value: _gender,
            icon: CupertinoIcons.person_2,
            onTap: () async {
              FocusScope.of(context).unfocus();
              final r = await pickOption(context, 'اختر الجنس', ['ذكر', 'أنثى']);
              if (r != null) setState(() => _gender = r);
            },
          ),
          const SizedBox(height: 12),
          AppField(
            controller: _email,
            hint: 'البريد الإلكتروني',
            icon: CupertinoIcons.mail,
            keyboard: TextInputType.emailAddress,
            ltr: true,
            action: TextInputAction.done,
            onSubmitted: (_) => _go(),
          ),
          const SizedBox(height: 22),
          PrimaryButton(label: 'إنشاء حساب', loading: _loading, onTap: _go),
          const SizedBox(height: 22),
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Text('لديك حساب؟ تسجيل الدخول',
                style: ts(15.5, color: C.green, w: FontWeight.w600)),
          ),
        ]),
      );
}
