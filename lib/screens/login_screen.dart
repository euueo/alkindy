import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../services/email_otp.dart';
import '../services/firebase_rest.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'admin_login_screen.dart';
import 'otp_screen.dart';
import 'register_screen.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child, this.showAdmin = true, this.showBack = false});
  final Widget child;
  final bool showAdmin, showBack;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Stack(children: [
            Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 70, 24, 30),
                child: child,
              ),
            ),
            if (showAdmin)
              Positioned(
                top: 10,
                left: 16,
                child: RoundBtn(
                    icon: CupertinoIcons.shield_fill,
                    onTap: () => pushPage(context, const AdminLoginScreen())),
              ),
            if (showBack)
              Positioned(
                top: 10,
                right: 16,
                child: RoundBtn(
                    icon: CupertinoIcons.chevron_forward,
                    onTap: () => Navigator.of(context).maybePop()),
              ),
          ]),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    FocusScope.of(context).unfocus();
    final email = _email.text.trim().toLowerCase();
    if (!validEmail(email)) {
      showMsg(context, 'بريد غير صالح', 'يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    setState(() => _loading = true);
    try {
      final exists = await FirebaseRest.instance.get('emails/${emailKey(email)}', auth: false);
      if (exists == null) {
        if (mounted) {
          showMsg(context, 'لا يوجد حساب', 'لا يوجد حساب بهذا البريد. اضغط على «إنشاء حساب».');
        }
        return;
      }
      final dev = await OtpService.send(email, '');
      if (!mounted) return;
      pushPage(context, OtpScreen(email: email, mode: OtpMode.login, devCode: dev));
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّرت المتابعة', errText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        child: Column(children: [
          Image.asset('assets/icon/icon.png', width: 150, height: 150),
          const SizedBox(height: 14),
          Text('تسجيل الدخول', style: ts(28, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('أدخل بريدك الإلكتروني لتسجيل الدخول',
              style: ts(15, w: FontWeight.w500, color: C.sub)),
          const SizedBox(height: 30),
          AppField(
            controller: _email,
            hint: 'البريد الإلكتروني',
            icon: CupertinoIcons.mail,
            keyboard: TextInputType.emailAddress,
            ltr: true,
            action: TextInputAction.done,
            onSubmitted: (_) => _go(),
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'تسجيل الدخول', loading: _loading, onTap: _go),
          const SizedBox(height: 26),
          GestureDetector(
            onTap: () => pushPage(context, const RegisterScreen()),
            child: Text('ليس لديك حساب؟ إنشاء حساب',
                style: ts(15.5, color: C.green, w: FontWeight.w600)),
          ),
        ]),
      );
}
