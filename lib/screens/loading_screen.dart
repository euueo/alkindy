import 'package:flutter/material.dart';
import '../config.dart';
import '../theme.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});
  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Animation<double> _iv(double a, double b, Curve k) =>
      CurvedAnimation(parent: _c, curve: Interval(a, b, curve: k));

  @override
  Widget build(BuildContext context) {
    final logo = _iv(0, 0.5, Curves.easeOutBack);
    final fade = _iv(0, 0.35, Curves.easeOut);
    final text = _iv(0.3, 0.65, Curves.easeOutCubic);
    final bar = _iv(0.1, 1.0, Curves.easeInOutCubic);
    return Scaffold(
      backgroundColor: C.bg,
      body: SizedBox.expand(
        child: Stack(alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Opacity(
              opacity: fade.value,
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [C.blue.withAlpha(50), Colors.transparent])),
              ),
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Opacity(
                opacity: fade.value,
                child: Transform.scale(
                    scale: 0.6 + 0.4 * logo.value,
                    child: Image.asset('assets/icon/icon.png', width: 190, height: 190)),
              ),
            ),
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Opacity(
                opacity: text.value,
                child: Transform.translate(
                  offset: Offset(0, -30 + 16 * (1 - text.value)),
                  child: Column(children: [
                    Text(AppConfig.appName,
                        style: ts(38, w: FontWeight.w800, spacing: 1)),
                    const SizedBox(height: 6),
                    Text(AppConfig.schoolName, style: ts(15, w: FontWeight.w500, color: C.sub)),
                  ]),
                ),
              ),
            ),
          ]),
          Positioned(
            bottom: 96,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => SizedBox(
                width: 120,
                height: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                      value: bar.value,
                      backgroundColor: C.surface2,
                      valueColor: const AlwaysStoppedAnimation(C.green)),
                ),
              ),
            ),
          ),
          Positioned(
              bottom: 50,
              child: Text('الإصدار ${AppConfig.version}',
                  style: ts(12, w: FontWeight.w500, color: C.hint))),
        ]),
      ),
    );
  }
}
