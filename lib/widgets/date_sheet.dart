import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../utils.dart';

Future<DateTime?> pickDate(BuildContext context,
    {required DateTime initial, required DateTime min, required DateTime max}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _DateSheet(initial: initial, min: min, max: max),
  );
}

class _DateSheet extends StatefulWidget {
  const _DateSheet({required this.initial, required this.min, required this.max});
  final DateTime initial, min, max;
  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  late int y, m, d;
  late FixedExtentScrollController _yc, _mc, _dc;
  final _old = <ScrollController>[];

  int get _dim => DateUtils.getDaysInMonth(y, m);

  @override
  void initState() {
    super.initState();
    y = widget.initial.year;
    m = widget.initial.month;
    d = widget.initial.day;
    _yc = FixedExtentScrollController(initialItem: y - widget.min.year);
    _mc = FixedExtentScrollController(initialItem: m - 1);
    _dc = FixedExtentScrollController(initialItem: d - 1);
  }

  @override
  void dispose() {
    _yc.dispose();
    _mc.dispose();
    _dc.dispose();
    for (final c in _old) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetDay() {
    if (d > _dim) d = _dim;
    _old.add(_dc);
    _dc = FixedExtentScrollController(initialItem: d - 1);
  }

  Widget _wheel(Key? key, FixedExtentScrollController c, List<String> items,
      ValueChanged<int> onChanged) {
    return CupertinoPicker(
      key: key,
      scrollController: c,
      itemExtent: 42,
      onSelectedItemChanged: onChanged,
      children: [
        for (final s in items) Center(child: Text(s, style: ts(19)))
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = [for (var i = widget.min.year; i <= widget.max.year; i++) i];
    return Container(
      height: 340,
      decoration: const BoxDecoration(
          color: C.surface2, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      child: SafeArea(
        top: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: Row(children: [
              GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text('إلغاء', style: ts(16, color: C.sub))),
              Expanded(
                  child: Text('اختر التاريخ',
                      textAlign: TextAlign.center, style: ts(17, w: FontWeight.w700))),
              GestureDetector(
                onTap: () {
                  var r = DateTime(y, m, d.clamp(1, _dim));
                  if (r.isBefore(widget.min)) r = widget.min;
                  if (r.isAfter(widget.max)) r = widget.max;
                  Navigator.pop(context, r);
                },
                child: Text('تم', style: ts(16, w: FontWeight.w800, color: C.green)),
              ),
            ]),
          ),
          Expanded(
            child: Row(children: [
              Expanded(
                  flex: 2,
                  child: _wheel(ValueKey('d$y-$m'), _dc,
                      [for (var i = 1; i <= _dim; i++) '$i'], (i) => d = i + 1)),
              Expanded(
                  flex: 4,
                  child: _wheel(null, _mc, kMonths, (i) {
                    setState(() {
                      m = i + 1;
                      _resetDay();
                    });
                  })),
              Expanded(
                  flex: 3,
                  child: _wheel(null, _yc, [for (final v in years) '$v'], (i) {
                    setState(() {
                      y = years[i];
                      _resetDay();
                    });
                  })),
            ]),
          ),
        ]),
      ),
    );
  }
}
