import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/money.dart';
import '../presentation/merchant_detail_cubit.dart';

class StatementExportService {
  Future<Uint8List> buildPdf({
    required MerchantDetailState state,
    required Locale locale,
    String? storeName,
  }) async {
    await initializeDateFormatting(locale.languageCode, null);
    final googleSansData = await rootBundle.load('assets/fonts/sans.ttf');
    final tajawalBoldData = await rootBundle.load(
      'assets/fonts/Tajawal/Tajawal-Bold.ttf',
    );
    final isArabic = locale.languageCode == 'ar';
    final googleSans = pw.Font.ttf(googleSansData);
    final tajawalBold = pw.Font.ttf(tajawalBoldData);
    final font = isArabic ? tajawalBold : googleSans;
    final boldFont = font;
    final fontFallback = isArabic ? [googleSans] : [tajawalBold];
    final document = pw.Document();
    final generationDate = DateFormat.yMMMd(
      locale.languageCode,
    ).format(DateTime.now());
    final finalLabel = state.balance > 0
        ? (isArabic ? 'المتبقي عليك' : 'Due')
        : state.balance < 0
        ? (isArabic ? 'رصيد لصالحك' : 'Credit balance')
        : (isArabic ? 'لا توجد مستحقات' : 'No outstanding balance');

    final statementRows = <pw.Widget>[
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(child: pw.Text(isArabic ? 'الرصيد' : 'Balance')),
            pw.Expanded(child: pw.Text(isArabic ? 'المبلغ' : 'Amount')),
            pw.Expanded(child: pw.Text(isArabic ? 'النوع' : 'Type')),
            pw.Expanded(flex: 2, child: pw.Text(isArabic ? 'ملاحظة' : 'Note')),
            pw.Expanded(child: pw.Text(isArabic ? 'التاريخ' : 'Date')),
          ],
        ),
      ),
    ];

    for (final position in state.timeline) {
      final entry = position.entry;
      final date = DateTime.tryParse(entry.transactionDate);
      final dateText = date == null
          ? entry.transactionDate
          : DateFormat.yMMMd(locale.languageCode).format(date);
      statementRows.add(
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 5),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  Money.format(position.runningBalance),
                  style: pw.TextStyle(font: font),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  entry.isDebt && entry.amount == 0
                      ? (isArabic ? 'المبلغ غير محدد' : 'Amount not set')
                      : Money.format(entry.amount),
                  style: pw.TextStyle(font: font),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  entry.isDebt
                      ? (isArabic ? 'دين' : 'Debt')
                      : (isArabic ? 'تحويلة' : 'Payment'),
                  style: pw.TextStyle(font: font),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  position.description?.isNotEmpty == true
                      ? position.description!
                      : '-',
                  style: pw.TextStyle(font: font),
                ),
              ),
              pw.Expanded(
                child: pw.Text(dateText, style: pw.TextStyle(font: font)),
              ),
            ],
          ),
        ),
      );
    }

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages: 1000,
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
          fontFallback: fontFallback,
        ),
        header: (context) => pw.Directionality(
          textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Text(
            isArabic ? 'كشف حساب - دفتري' : 'Daftari account statement',
            style: pw.TextStyle(
              font: font,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        build: (context) => [
          pw.Directionality(
            textDirection: isArabic
                ? pw.TextDirection.rtl
                : pw.TextDirection.ltr,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                if (storeName != null && storeName.trim().isNotEmpty)
                  pw.Text(
                    storeName.trim(),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                pw.Text(
                  '${isArabic ? 'كشف حساب' : 'Statement'} - ${state.merchant.name}',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  '${isArabic ? 'تاريخ الإصدار' : 'Generation date'}: $generationDate',
                  style: pw.TextStyle(font: font),
                ),
                pw.SizedBox(height: 16),
              ],
            ),
          ),
          ...statementRows,
          pw.SizedBox(height: 16),
          pw.Directionality(
            textDirection: isArabic
                ? pw.TextDirection.rtl
                : pw.TextDirection.ltr,
            child: pw.Text(
              '$finalLabel: ${Money.format(state.balance.abs())}',
              style: pw.TextStyle(
                font: font,
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  Future<File> createStatementFile({
    required MerchantDetailState state,
    required Locale locale,
    String? storeName,
  }) async {
    final bytes = await buildPdf(
      state: state,
      locale: locale,
      storeName: storeName,
    );
    final documents = await getApplicationDocumentsDirectory();
    final safeName = state.merchant.name
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .trim();
    final fileName =
        'statement-${safeName.isEmpty ? state.merchant.id : safeName}-${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File(p.join(documents.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> shareStatement({
    required MerchantDetailState state,
    required Locale locale,
    String? storeName,
  }) async {
    final file = await createStatementFile(
      state: state,
      locale: locale,
      storeName: storeName,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: locale.languageCode == 'ar'
            ? 'كشف حساب ${state.merchant.name}'
            : 'Statement for ${state.merchant.name}',
      ),
    );
  }
}
