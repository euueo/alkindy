import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  static const _titles = ['أهلاً بك في الكندي', 'طلب إجازة بخطوات بسيطة', 'تواصل مع الإدارة'];
  static const _subs = [
    'تطبيق إعدادية الكندي للبنين، يجمع الطلاب والإدارة في مكان واحد.',
    'قدّم طلب الإجازة وأرفق صورتك، ويصل إلى الإدارة كملف PDF جاهز.',
    'افتح تذكرة وتابع الرد، وستصلك إشعارات بكل قرار يخص طلباتك.',
  ];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (_i == 2) {
      context.read<AppState>().finishOnboarding();
    } else {
      _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == 2;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          SizedBox(
            height: 52,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: last ? 0 : 1,
                child: TextButton(
                  onPressed: last ? null : () => context.read<AppState>().finishOnboarding(),
                  child: Text('تخطي', style: ts(15, color: C.sub)),
                ),
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pc,
              onPageChanged: (v) => setState(() => _i = v),
              children: const [_Art(0), _Art(1), _Art(2)],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(_titles[_i],
                    key: ValueKey('t$_i'),
                    textAlign: TextAlign.center,
                    style: ts(27, w: FontWeight.w800)),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(_subs[_i],
                    key: ValueKey('s$_i'),
                    textAlign: TextAlign.center,
                    style: ts(15.5, w: FontWeight.w500, color: C.sub, height: 1.55)),
              ),
              const SizedBox(height: 26),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var k = 0; k < 3; k++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: k == _i ? 34 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: k == _i ? Colors.white : C.border,
                        borderRadius: BorderRadius.circular(5)),
                  ),
              ]),
              const SizedBox(height: 22),
              PrimaryButton(
                  label: last ? 'ابدأ الآن' : 'التالي',
                  icon: last ? CupertinoIcons.checkmark : CupertinoIcons.arrow_left,
                  onTap: _next),
              const SizedBox(height: 24),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Art extends StatelessWidget {
  const _Art(this.i);
  final int i;

  Widget _chip(IconData ic, Color c) => Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
            color: C.surface2,
            shape: BoxShape.circle,
            border: Border.all(color: C.border)),
        child: Icon(ic, color: c, size: 26),
      );

  Widget _bar(double w, Color c) => Container(
      width: w,
      height: 8,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)));

  Widget _content() {
    switch (i) {
      case 0:
        return Stack(alignment: Alignment.center, children: [
          Image.asset('assets/icon/icon.png', width: 230, height: 230),
          Positioned(top: 30, right: 14, child: _chip(CupertinoIcons.calendar, C.green)),
          Positioned(bottom: 34, left: 10, child: _chip(CupertinoIcons.bell_fill, C.orange)),
        ]);
      case 1:
        return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          Container(
            width: 176,
            height: 220,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: C.surface2,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: C.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: C.border, shape: BoxShape.circle),
                    child: const Icon(CupertinoIcons.person_fill, size: 20, color: C.sub)),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _bar(60, C.sub), _bar(40, C.border)
                ]),
              ]),
              const SizedBox(height: 10),
              _bar(130, C.border), _bar(110, C.border), _bar(120, C.border), _bar(70, C.border),
              const Spacer(),
              Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: C.red.withAlpha(40), borderRadius: BorderRadius.circular(8)),
                  child: Text('PDF', style: ts(12, w: FontWeight.w800, color: C.red))),
            ]),
          ),
          Positioned(
            bottom: 8,
            left: 28,
            child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                    color: C.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: C.bg, width: 5)),
                child: const Icon(CupertinoIcons.checkmark, color: Colors.white, size: 30)),
          ),
        ]);
      default:
        return Stack(alignment: Alignment.center, children: [
          Positioned(
            top: 40,
            right: 20,
            child: Container(
              width: 190,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: C.surface2,
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(22),
                      topRight: Radius.circular(22),
                      bottomLeft: Radius.circular(22),
                      bottomRight: Radius.circular(6)),
                  border: Border.all(color: C.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _bar(150, C.sub), _bar(100, C.border)
              ]),
            ),
          ),
          Positioned(
            bottom: 50,
            left: 20,
            child: Container(
              width: 190,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: C.green,
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(22),
                      topRight: Radius.circular(22),
                      bottomRight: Radius.circular(22),
                      bottomLeft: Radius.circular(6))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _bar(140, Colors.white), _bar(90, Colors.white70)
              ]),
            ),
          ),
          Positioned(bottom: 10, right: 40, child: _chip(CupertinoIcons.chat_bubble_2_fill, C.green)),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 300,
          height: 300,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: 290,
              height: 290,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [C.green.withAlpha(40), Colors.transparent])),
            ),
            _content(),
          ]),
        ),
      );
}
