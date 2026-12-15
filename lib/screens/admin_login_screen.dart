import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});
  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController(), _pass = TextEditingController();
  bool _loading = false, _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    FocusScope.of(context).unfocus();
    if (!validEmail(_email.text) || _pass.text.isEmpty) {
      showMsg(context, 'بيانات ناقصة', 'أدخل البريد الإلكتروني وكلمة المرور.');
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<AppState>().loginTeacher(_email.text, _pass.text);
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) showMsg(context, 'تعذّر الدخول', errText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        showAdmin: false,
        showBack: true,
        child: Column(children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: C.blue.withAlpha(36), shape: BoxShape.circle),
            child: const Icon(CupertinoIcons.shield_fill, color: C.blue, size: 46),
          ),
          const SizedBox(height: 22),
          Text('دخول الإدارة', style: ts(28, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('خاص بالأساتذة وإدارة المدرسة',
              style: ts(15, w: FontWeight.w500, color: C.sub)),
          const SizedBox(height: 30),
          AppField(
            controller: _email,
            hint: 'البريد الإلكتروني الإداري',
            icon: CupertinoIcons.mail,
            keyboard: TextInputType.emailAddress,
            ltr: true,
            action: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          AppField(
            controller: _pass,
            hint: 'كلمة المرور',
            icon: CupertinoIcons.lock,
            obscure: _hide,
            ltr: true,
            action: TextInputAction.done,
            onSubmitted: (_) => _go(),
            suffix: GestureDetector(
              onTap: () => setState(() => _hide = !_hide),
              child: Icon(_hide ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                  size: 20, color: C.sub),
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(label: 'دخول', loading: _loading, onTap: _go),
        ]),
      );
}
