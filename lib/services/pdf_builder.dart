import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../config.dart';
import '../models.dart';
import '../utils.dart';

pw.Font? _reg, _bold;

Future<Uint8List> buildLeavePdf(LeaveRequest l, Uint8List? selfie) async {
  _reg ??= await PdfGoogleFonts.cairoRegular();
  _bold ??= await PdfGoogleFonts.cairoBold();
  const green = PdfColor.fromInt(0xFF15C95D);

  pw.Widget t(String s,
          {double size = 12,
          bool bold = false,
          PdfColor color = PdfColors.black,
          pw.TextAlign align = pw.TextAlign.right}) =>
      pw.Text(s,
          textDirection: pw.TextDirection.rtl,
          textAlign: align,
          style: pw.TextStyle(font: bold ? _bold : _reg, fontSize: size, color: color));

  pw.Widget row(String label, String value, {PdfColor? valueColor}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 9),
        decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.6))),
        child: pw.Row(children: [
          pw.Expanded(child: t(value, size: 13, bold: true, color: valueColor ?? PdfColors.black)),
          pw.SizedBox(width: 12),
          pw.SizedBox(width: 120, child: t(label, size: 12, color: PdfColors.grey700)),
        ]),
      );

  final statusText = {
        'pending': 'قيد المراجعة',
        'approved': 'تمت الموافقة',
        'rejected': 'مرفوض',
        'postponed': 'مؤجَّل',
      }[l.status] ??
      l.status;
  final statusColor = {
        'pending': PdfColors.orange800,
        'approved': PdfColors.green700,
        'rejected': PdfColors.red700,
        'postponed': PdfColors.blue700,
      }[l.status] ??
      PdfColors.black;

  final photo = selfie == null
      ? pw.Container(
          width: 78,
          height: 78,
          decoration: pw.BoxDecoration(
              color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(10)))
      : pw.Container(
          width: 78,
          height: 78,
          decoration: pw.BoxDecoration(
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: green, width: 1.5),
            image: pw.DecorationImage(image: pw.MemoryImage(selfie), fit: pw.BoxFit.cover),
          ),
        );

  final doc = pw.Document(title: 'طلب إجازة', author: AppConfig.appName);
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(30),
    build: (ctx) => pw.Container(
      padding: const pw.EdgeInsets.all(24),
      decoration: pw.BoxDecoration(
          border: pw.Border.all(color: green, width: 1.5),
          borderRadius: pw.BorderRadius.circular(14)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          photo,
          pw.SizedBox(width: 16),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              t(AppConfig.schoolName, size: 22, bold: true),
              pw.SizedBox(height: 4),
              t('وثيقة طلب إجازة مدرسية', size: 13, color: PdfColors.grey700),
              pw.SizedBox(height: 4),
              t('رقم الطلب: ${l.id.toUpperCase()}', size: 9, color: PdfColors.grey600),
            ]),
          ),
        ]),
        pw.SizedBox(height: 14),
        pw.Divider(color: green, thickness: 1.2),
        pw.SizedBox(height: 8),
        row('اسم الطالب الرباعي', l.fullName),
        row('المرحلة الدراسية', l.grade),
        row('الشعبة', l.section),
        row('بداية الإجازة', fmtIso(l.from)),
        row('نهاية الإجازة', fmtIso(l.to)),
        row('عدد الأيام', daysLabel(l.days)),
        row('تاريخ تقديم الطلب', fmtDateTime(l.createdAt)),
        row('حالة الطلب', statusText, valueColor: statusColor),
        if (l.decidedAt > 0) row('تاريخ القرار', fmtDateTime(l.decidedAt)),
        if (l.decidedBy.isNotEmpty) row('صاحب القرار', l.decidedBy),
        pw.SizedBox(height: 40),
        pw.Center(
            child: t('صدرت هذه الوثيقة إلكترونياً عبر تطبيق ${AppConfig.appName}',
                size: 9, color: PdfColors.grey600, align: pw.TextAlign.center)),
      ]),
    ),
  ));
  return doc.save();
}
