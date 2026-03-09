import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/invoice.dart';
import '../models/client.dart';
import '../services/mock_db_service.dart';

class InvoicePdfService {
  static Future<void> generateAndPrintPdf(Invoice invoice, {String copyType = 'Original Copy'}) async {
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await PdfGoogleFonts.notoSansRegular(),
        bold: await PdfGoogleFonts.notoSansBold(),
        italic: await PdfGoogleFonts.notoSansItalic(),
      ),
    );
    
    // Use live company data for branding/contact info if available, fallback to snapshot
    final company = MockDbService().activeCompany;
    
    final companyName = company?.name ?? invoice.companyNameSnapshot;
    final companyAddress = company?.address ?? invoice.companyAddressSnapshot ?? '';
    final companyPhone = company?.phone ?? invoice.companyPhoneSnapshot ?? '';
    final companyTaxId = company?.taxId ?? invoice.companyTaxIdSnapshot ?? '';
    final logoPath = company?.logoPath ?? invoice.companyLogoPathSnapshot;

    // Look up live client details to ensure phone, email, and GST are up-to-date
    final db = MockDbService();
    final clients = db.getClientsForCompany(company?.id ?? '');
    final Client? client = clients.cast<Client?>().firstWhere(
      (c) => c?.businessName == invoice.customerName,
      orElse: () => null,
    );
    final clientPhone = client?.phone ?? '';
    final clientEmail = client?.email ?? '';
    final clientGstTaxId = client?.gstTaxId ?? '';

    pw.ImageProvider? logoImage;
    if (logoPath != null) {
      try {
        if (logoPath.startsWith('base64:')) {
          final bytes = base64Decode(logoPath.substring(7));
          logoImage = pw.MemoryImage(bytes);
        } else if (logoPath.startsWith('assets/')) {
          final byteData = await rootBundle.load(logoPath);
          logoImage = pw.MemoryImage(byteData.buffer.asUint8List());
        } else {
          final file = File(logoPath);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            logoImage = pw.MemoryImage(bytes);
          }
        }
      } catch (e) {
        // Fallback or ignore
      }
    }

    final pagesToGenerate = copyType == 'Both' 
        ? ['Original Copy', 'Customer Copy'] 
        : [copyType];

    for (final type in pagesToGenerate) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => [
            _buildHeader(companyName, companyAddress, companyPhone, companyTaxId, logoImage, type),
            pw.SizedBox(height: 20),
            _buildInfoBlock(invoice),
            pw.SizedBox(height: 20),
            _buildAddresses(invoice, clientPhone: clientPhone, clientEmail: clientEmail, clientGstTaxId: clientGstTaxId),
            pw.SizedBox(height: 20),
            _buildItemTable(invoice),
            pw.SizedBox(height: 20),
            _buildFooter(invoice),
          ],
        ),
      );
    }

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Invoice_${invoice.id}.pdf',
    );
  }

  static pw.Widget _buildHeader(String companyName, String address, String phone, String taxId, pw.ImageProvider? logo, String copyType) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (logo != null) pw.Container(width: 80, height: 80, child: pw.Image(logo, fit: pw.BoxFit.contain)),
            if (logo != null) pw.SizedBox(height: 8),
            pw.Text('From:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.grey700)),
            pw.SizedBox(height: 2),
            pw.Text(companyName, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(address, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            if (phone.isNotEmpty) pw.Text('Phone: $phone', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            if (taxId.isNotEmpty) pw.Text('Tax ID: $taxId', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('INVOICE', style: pw.TextStyle(fontSize: 36, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
            pw.SizedBox(height: 4),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
              child: pw.Text(copyType.toUpperCase(), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildInfoBlock(Invoice invoice) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey400),
          bottom: pw.BorderSide(color: PdfColors.grey400),
        ),
      ),
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Invoice#', invoice.id),
                _buildInfoRow('Invoice Date', _formatDate(invoice.date)),
                _buildInfoRow('Terms', invoice.terms ?? 'Due on Receipt'),
                _buildInfoRow('Due Date', _formatDate(invoice.dueDate ?? invoice.date)),
              ],
            ),
          ),
          pw.Expanded(child: pw.Container()), // Spacer mimicking design
        ],
      ),
    );
  }

  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(width: 80, child: pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10))),
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
        ],
      ),
    );
  }

  static pw.Widget _buildAddresses(
    Invoice invoice, {
    String clientPhone = '',
    String clientEmail = '',
    String clientGstTaxId = '',
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Bill To', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                pw.SizedBox(height: 4),
                pw.Text(invoice.customerName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                if (invoice.billToAddress != null && invoice.billToAddress!.isNotEmpty)
                  pw.Text(invoice.billToAddress!, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                // Synced live client details
                if (clientPhone.isNotEmpty)
                  pw.Text('Phone: $clientPhone', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                if (clientEmail.isNotEmpty)
                  pw.Text('Email: $clientEmail', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                if (clientGstTaxId.isNotEmpty)
                  pw.Text('GST/Tax ID: $clientGstTaxId', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey400),
                bottom: pw.BorderSide(color: PdfColors.grey400),
                right: pw.BorderSide(color: PdfColors.grey400),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Ship To', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                pw.SizedBox(height: 4),
                pw.Text(invoice.customerName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                if (invoice.shipToAddress != null && invoice.shipToAddress!.isNotEmpty)
                  pw.Text(invoice.shipToAddress!, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700))
                else if (invoice.billToAddress != null && invoice.billToAddress!.isNotEmpty)
                  pw.Text(invoice.billToAddress!, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                if (clientPhone.isNotEmpty)
                  pw.Text('Phone: $clientPhone', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                if (clientEmail.isNotEmpty)
                  pw.Text('Email: $clientEmail', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                if (clientGstTaxId.isNotEmpty)
                  pw.Text('GST/Tax ID: $clientGstTaxId', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildItemTable(Invoice invoice) {
    final currencySymbol = MockDbService().activeCompany?.currencySymbol ?? invoice.companyCurrencySymbolSnapshot;
    final headers = ['#', 'Item & Description', 'Qty', 'Rate', 'Amount'];
    final data = invoice.items.asMap().entries.map((e) {
      final index = e.key + 1;
      final item = e.value;
      return [
        index.toString(),
        '${item.name}${item.sku.isNotEmpty ? ' [${item.sku}]' : ''}\n${item.description}',
        item.qty.toStringAsFixed(2),
        '$currencySymbol${item.rate.toStringAsFixed(2)}',
        '$currencySymbol${item.amount.toStringAsFixed(2)}',
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      border: pw.TableBorder.all(color: PdfColors.grey400),
      headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
      cellStyle: const pw.TextStyle(fontSize: 10),
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      columnWidths: {
        0: const pw.FlexColumnWidth(1),
        1: const pw.FlexColumnWidth(4),
        2: const pw.FlexColumnWidth(1.5),
        3: const pw.FlexColumnWidth(2),
        4: const pw.FlexColumnWidth(2),
      },
    );
  }

  static pw.Widget _buildFooter(Invoice invoice) {
    final currencySymbol = MockDbService().activeCompany?.currencySymbol ?? invoice.companyCurrencySymbolSnapshot;
    final subTotal = invoice.items.fold<double>(0, (sum, item) => sum + item.amount);
    final taxAmount = invoice.items.fold<double>(0, (sum, item) => sum + (item.amount * (item.taxRate / 100)));
    final total = subTotal + taxAmount;

    final defaultTerms = 'Full payment is due upon receipt of this invoice.\nLate payments may incur additional charges or\ninterest as per the applicable laws.';
    final activeTerms = MockDbService().activeCompany?.customTerms;
    final snapTerms = invoice.companyCustomTermsSnapshot;
    
    final termsText = (activeTerms != null && activeTerms.isNotEmpty) 
        ? activeTerms 
        : ((snapTerms != null && snapTerms.isNotEmpty) ? snapTerms : defaultTerms);

    return pw.Column(
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 2,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 20),
                  pw.Text('Terms & Conditions', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 4),
                  pw.Text(termsText, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                ],
              ),
            ),
            pw.Expanded(
              flex: 1,
              child: pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black)),
                child: pw.Column(
                  children: [
                    _buildSummaryRow('Sub Total', '$currencySymbol${subTotal.toStringAsFixed(2)}'),
                    pw.SizedBox(height: 4),
                    _buildSummaryRow('Tax', '$currencySymbol${taxAmount.toStringAsFixed(2)}'),
                    pw.SizedBox(height: 4),
                    _buildSummaryRow('Total', '$currencySymbol${total.toStringAsFixed(2)}', isBold: true),
                    pw.SizedBox(height: 4),
                    _buildSummaryRow('Balance Due', '$currencySymbol${total.toStringAsFixed(2)}', isBold: true),
                  ],
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 40),
        pw.Align(
          alignment: pw.Alignment.center,
          child: pw.Text('Aozora - www.aozoradesu.com', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600, fontStyle: pw.FontStyle.italic)),
        ),
      ],
    );
  }

  static pw.Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    final style = pw.TextStyle(fontSize: 10, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal);
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.Text(value, style: style),
      ],
    );
  }

  static String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return isoDate.split('T').first;
    }
  }
}
