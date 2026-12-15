import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme.dart';

Future<T?> pushPage<T>(BuildContext c, Widget w) =>
    Navigator.of(c).push<T>(CupertinoPageRoute<T>(builder: (_) => w));

// ---------------------------------------------------------------- press
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.97});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: on ? (_) => _set(true) : null,
      onTapUp: on ? (_) => _set(false) : null,
      onTapCancel: on ? () => _set(false) : null,
      onTap: widget.onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 90),
        opacity: _down ? 0.6 : 1,
        child: AnimatedScale(
            duration: const Duration(milliseconds: 90),
            scale: _down ? widget.scale : 1,
            child: widget.child),
      ),
    );
  }
}

class RoundBtn extends StatelessWidget {
  const RoundBtn({super.key, required this.icon, this.onTap, this.size = 42, this.color});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              color: C.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: C.border, width: 0.8)),
          child: Icon(icon, size: size * 0.48, color: color ?? C.text),
        ),
      );
}

// ---------------------------------------------------------------- buttons
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {super.key, required this.label, this.onTap, this.loading = false, this.icon,
      this.color = C.green, this.height = 56});
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? icon;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Pressable(
      onTap: loading ? null : onTap,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: disabled ? color.withAlpha(90) : color,
            borderRadius: BorderRadius.circular(18)),
        child: loading
            ? const CupertinoActivityIndicator(color: Colors.white)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Text(label, style: ts(17, w: FontWeight.w700)),
                if (icon != null) ...[
                  const SizedBox(width: 10),
                  Icon(icon, size: 20, color: Colors.white),
                ],
              ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- fields
class AppField extends StatefulWidget {
  const AppField({
    super.key, required this.controller, required this.hint, this.icon, this.keyboard,
    this.obscure = false, this.ltr = false, this.minLines = 1, this.maxLines = 1,
    this.action, this.onChanged, this.onSubmitted, this.suffix, this.autofocus = false,
  });
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final TextInputType? keyboard;
  final bool obscure, ltr, autofocus;
  final int minLines, maxLines;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged, onSubmitted;
  final Widget? suffix;
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  final _f = FocusNode();
  @override
  void initState() {
    super.initState();
    _f.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _f.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: focused ? C.green : C.border, width: focused ? 1.4 : 1)),
      child: Row(children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 22, color: focused ? C.green : C.sub),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: _f,
            obscureText: widget.obscure,
            keyboardType: widget.keyboard,
            textInputAction: widget.action,
            minLines: widget.obscure ? 1 : widget.minLines,
            maxLines: widget.obscure ? 1 : widget.maxLines,
            autofocus: widget.autofocus,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            textAlign: widget.ltr ? TextAlign.right : TextAlign.start,
            textDirection: widget.ltr ? TextDirection.ltr : null,
            cursorColor: C.green,
            style: ts(16),
            decoration: InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
              hintText: widget.hint,
              hintStyle: ts(16, w: FontWeight.w500, color: C.hint),
            ),
          ),
        ),
        if (widget.suffix != null) widget.suffix!,
      ]),
    );
  }
}

class SelectField extends StatelessWidget {
  const SelectField({super.key, required this.hint, required this.onTap, this.value, this.icon});
  final String hint;
  final String? value;
  final IconData? icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.border)),
          child: Row(children: [
            if (icon != null) ...[Icon(icon, size: 22, color: C.sub), const SizedBox(width: 12)],
            Expanded(
                child: Text(value ?? hint,
                    style: ts(16, color: value == null ? C.hint : C.text,
                        w: value == null ? FontWeight.w500 : FontWeight.w600))),
            const Icon(CupertinoIcons.chevron_down, size: 16, color: C.sub),
          ]),
        ),
      );
}

class ChoiceTiles extends StatelessWidget {
  const ChoiceTiles(
      {super.key, required this.options, required this.value, required this.onChanged, this.height = 56});
  final List<String> options;
  final String? value;
  final ValueChanged<String> onChanged;
  final double height;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Pressable(
              onTap: () => onChanged(options[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: height,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == options[i] ? C.green.withAlpha(38) : C.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: value == options[i] ? C.green : C.border,
                      width: value == options[i] ? 1.5 : 1),
                ),
                child: Text(options[i],
                    textAlign: TextAlign.center,
                    style: ts(14, color: value == options[i] ? C.green : C.text, height: 1.3)),
              ),
            ),
          ),
        ],
      ]);
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(text, style: ts(14, color: C.sub, w: FontWeight.w700)),
      );
}

// ---------------------------------------------------------------- cards
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
            color: color ?? C.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: C.border, width: 0.8)),
        child: child,
      );
}

class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key, required this.icon, required this.color, required this.title,
    required this.subtitle, this.trailing, this.onTap, this.dot = false,
  });
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dot;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: C.border, width: 0.8)),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: color.withAlpha(40), shape: BoxShape.circle),
                  child: Icon(icon, size: 22, color: color)),
              if (dot)
                Positioned(
                    top: -1,
                    right: -1,
                    child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                            color: C.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: C.surface, width: 2)))),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15.5, w: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, w: FontWeight.w500, color: C.sub, height: 1.35)),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ]),
        ),
      );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.teacher = false});
  final String status;
  final bool teacher;
  @override
  Widget build(BuildContext context) {
    late String t;
    late Color c;
    switch (status) {
      case 'pending': t = 'قيد المراجعة'; c = C.orange; break;
      case 'approved': t = 'تمت الموافقة'; c = C.green; break;
      case 'rejected': t = 'مرفوض'; c = C.red; break;
      case 'postponed': t = 'مؤجَّل'; c = C.blue; break;
      case 'open': t = 'مفتوحة'; c = C.green; break;
      case 'studentClosed': t = teacher ? 'أغلقها الطالب' : 'مغلقة'; c = C.sub; break;
      case 'log': t = teacher ? 'سجل' : 'مغلقة'; c = C.sub; break;
      case 'closed': t = 'مغلقة'; c = C.sub; break;
      default: t = status; c = C.sub;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withAlpha(36), borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: ts(12, w: FontWeight.w700, color: c)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 56),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: C.surface2, shape: BoxShape.circle),
              child: Icon(icon, size: 38, color: C.sub)),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: ts(18, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: ts(14, w: FontWeight.w500, color: C.sub, height: 1.5)),
        ]),
      );
}

class IosBar extends StatelessWidget {
  const IosBar({super.key, required this.title, this.subtitle, this.trailing, this.back = true});
  final String title;
  final Widget? subtitle;
  final Widget? trailing;
  final bool back;
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(children: [
            back
                ? RoundBtn(
                    icon: CupertinoIcons.chevron_forward,
                    onTap: () => Navigator.of(context).maybePop())
                : const SizedBox(width: 42),
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ts(17, w: FontWeight.w700)),
                if (subtitle != null) ...[const SizedBox(height: 3), subtitle!],
              ]),
            ),
            SizedBox(width: 42, child: trailing),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- dialogs
Future<void> showMsg(BuildContext context, String title, String message) =>
    showCupertinoDialog<void>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(message)),
        actions: [
          CupertinoDialogAction(
              isDefaultAction: true, onPressed: () => Navigator.pop(c), child: const Text('حسناً'))
        ],
      ),
    );

Future<bool> confirmDialog(BuildContext context, String title, String message,
    {String confirm = 'تأكيد', bool destructive = false}) async {
  final r = await showCupertinoDialog<bool>(
    context: context,
    builder: (c) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(message)),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        CupertinoDialogAction(
            isDestructiveAction: destructive,
            isDefaultAction: !destructive,
            onPressed: () => Navigator.pop(c, true),
            child: Text(confirm)),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(BuildContext context, String title, String hint) async {
  final ctl = TextEditingController();
  final r = await showCupertinoDialog<String>(
    context: context,
    builder: (c) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: CupertinoTextField(
          controller: ctl,
          placeholder: hint,
          minLines: 2,
          maxLines: 4,
          style: ts(15, w: FontWeight.w500),
          placeholderStyle: ts(15, w: FontWeight.w500, color: C.hint),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(8)),
        ),
      ),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(c, ctl.text.trim()),
            child: const Text('إرسال')),
      ],
    ),
  );
  return (r == null || r.isEmpty) ? null : r;
}

Future<String?> pickOption(BuildContext context, String title, List<String> options) =>
    showCupertinoModalPopup<String>(
      context: context,
      builder: (c) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final o in options)
            CupertinoActionSheetAction(onPressed: () => Navigator.pop(c, o), child: Text(o))
        ],
        cancelButton:
            CupertinoActionSheetAction(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
      ),
    );

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, textAlign: TextAlign.center, style: ts(14)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.surface2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      duration: const Duration(seconds: 2),
    ));
}
