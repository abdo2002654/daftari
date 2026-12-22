import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../debts/domain/debt_item.dart';

class TransactionPdfData {
  const TransactionPdfData({
    required this.merchantName,
    required this.transactionDate,
    required this.isDebt,
    required this.amount,
    required this.description,
    required this.items,
  });

  final String merchantName;
  final String transactionDate;
  final bool isDebt;
  final int amount;
  final String? description;
  final List<DebtItem> items;
}

class TransactionPdfBuilder {
  const TransactionPdfBuilder();

  Future<Uint8List> buildPdf({
    required TransactionPdfData transaction,
    required Locale locale,
    required AppLocalizations l10n,
  }) async {
    await initializeDateFormatting(locale.languageCode, null);
    final tajawalRegularData = await rootBundle.load(
      'assets/fonts/Tajawal/Tajawal-Regular.ttf',
    );
    final tajawalBoldData = await rootBundle.load(
      'assets/fonts/Tajawal/Tajawal-Bold.ttf',
    );
    final googleSansData = await rootBundle.load('assets/fonts/sans.ttf');
    final tajawalRegular = pw.Font.ttf(tajawalRegularData);
    final tajawalBold = pw.Font.ttf(tajawalBoldData);
    final googleSans = pw.Font.ttf(googleSansData);
    final isArabic = locale.languageCode == 'ar';
    final font = isArabic ? tajawalRegular : googleSans;
    final boldFont = isArabic ? tajawalBold : googleSans;
    final fontFallback = isArabic ? [googleSans] : [tajawalRegular];
    final textDirection = isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final now = DateTime.now();
    final generationDate = DateFormat.yMMMd(locale.languageCode).format(now);
    final generationTime = DateFormat.Hm(locale.languageCode).format(now);
    final date = DateTime.tryParse(transaction.transactionDate);
    final transactionDate = date == null
        ? transaction.transactionDate
        : DateFormat.yMMMd(locale.languageCode).format(date);
    final document = pw.Document();
    pw.Widget text(
      String value, {
      required pw.TextStyle style,
    }) => pw.Directionality(
      textDirection: textDirection,
      child: pw.Text(value, style: style),
    );
    final details = <pw.Widget>[
      text(l10n.appBrand, style: pw.TextStyle(font: boldFont, fontSize: 18)),
      pw.SizedBox(height: 4),
      text(
        l10n.transactionPdfTitle,
        style: pw.TextStyle(font: boldFont, fontSize: 16),
      ),
      pw.SizedBox(height: 16),
      text(
        '${l10n.merchantName}: ${transaction.merchantName}',
        style: pw.TextStyle(font: font, fontSize: 12),
      ),
      pw.SizedBox(height: 6),
      text(
        '${l10n.transactionDate}: $transactionDate',
        style: pw.TextStyle(font: font),
      ),
      pw.SizedBox(height: 6),
      text(
        '${l10n.transactionType}: '
        '${transaction.isDebt ? l10n.debtType : l10n.paymentType}',
        style: pw.TextStyle(font: font),
      ),
      pw.SizedBox(height: 6),
      text(
        '${l10n.amount}: ${Money.format(transaction.amount)}',
        style: pw.TextStyle(font: boldFont, fontSize: 14),
      ),
      pw.SizedBox(height: 6),
      text(
        '${l10n.description}: '
        '${transaction.description?.isNotEmpty == true ? transaction.description : ''}',
        style: pw.TextStyle(font: font),
      ),
    ];
    if (transaction.isDebt && transaction.items.isNotEmpty) {
      details
        ..add(pw.SizedBox(height: 16))
        ..add(
          text(l10n.products, style: pw.TextStyle(font: boldFont, fontSize: 13)),
        )
        ..add(pw.SizedBox(height: 6));
      const rowsPerPage = 10;
      for (
        var start = 0;
        start < transaction.items.length;
        start += rowsPerPage
      ) {
        if (start > 0) details.add(pw.NewPage());
        final end = (start + rowsPerPage).clamp(0, transaction.items.length);
        details.add(
          pw.TableHelper.fromTextArray(
            headers: [
              l10n.numberSign,
              l10n.productName,
              l10n.quantity,
              l10n.unitPrice,
              l10n.lineTotal,
            ],
            data: [
              for (var index = start; index < end; index++)
                [
                  '${index + 1}',
                  transaction.items[index].name,
                  DebtItemCalculator.formatQuantity(
                    transaction.items[index].quantityMilli,
                  ),
                  Money.format(transaction.items[index].unitPrice),
                  Money.format(transaction.items[index].lineTotal),
                ],
              if (end == transaction.items.length)
                [
                  '',
                  l10n.productTotal,
                  '',
                  '',
                  Money.format(transaction.amount),
                ],
            ],
            headerCount: 1,
            headerStyle: pw.TextStyle(font: boldFont, fontSize: 9),
            cellStyle: pw.TextStyle(font: font, fontSize: 9),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey300,
            ),
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
            columnWidths: {
              0: const pw.FixedColumnWidth(24),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FlexColumnWidth(1.2),
              3: const pw.FlexColumnWidth(1.8),
              4: const pw.FlexColumnWidth(1.8),
            },
            headerDirection: textDirection,
            tableDirection: textDirection,
          ),
        );
      }
    }

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages: 20,
        textDirection: textDirection,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
          fontFallback: fontFallback,
        ),
        footer: (_) => pw.Directionality(
          textDirection: textDirection,
          child: pw.Align(
            alignment: pw.Alignment.center,
            child: pw.Text(
              '${l10n.generationDateTime}: $generationDate $generationTime',
              style: pw.TextStyle(font: font, fontSize: 9),
            ),
          ),
        ),
        build: (_) => details,
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  Future<void> shareTransaction({
    required TransactionPdfData transaction,
    required Locale locale,
    required AppLocalizations l10n,
  }) async {
    final bytes = await buildPdf(
      transaction: transaction,
      locale: locale,
      l10n: l10n,
    );
    final directory = await getTemporaryDirectory();
    final file = File(
      p.join(directory.path, _fileName(transaction)),
    );
    await file.writeAsBytes(bytes, flush: true);
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: '${l10n.transactionDetails} - ${transaction.merchantName}',
        ),
      );
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  String _fileName(TransactionPdfData transaction) {
    final merchant = transaction.merchantName
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'[. ]+$'), '');
    final safeMerchant = merchant.isEmpty ? 'merchant' : merchant.substring(
      0,
      merchant.length > 50 ? 50 : merchant.length,
    );
    final date = transaction.transactionDate.replaceAll(
      RegExp(r'[^0-9-]'),
      '',
    );
    final type = transaction.isDebt ? 'debt' : 'payment';
    return 'daftari-$safeMerchant-${date.isEmpty ? 'unknown-date' : date}-$type.pdf';
  }
}
