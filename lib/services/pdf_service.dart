// lib/services/pdf_service.dart

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import '../utils/theme.dart';

class PdfService {
  static final _blue = PdfColor.fromHex('#1565C0');
  static final _lightBlue = PdfColor.fromHex('#E3F2FD');
  static final _gray = PdfColor.fromHex('#718096');
  static final _black = PdfColor.fromHex('#1A202C');
  static final _border = PdfColor.fromHex('#E2E8F0');
  static final _success = PdfColor.fromHex('#38A169');
  static final _red = PdfColor.fromHex('#E53E3E');

  static String _fmtCurrency(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
        .format(amount);
  }

  static String _fmtDate(DateTime d) {
    return DateFormat('dd MMMM yyyy', 'id_ID').format(d);
  }

  // ---- QUOTATION PDF ----
  static Future<File> generateQuotationPdf(
      QuotationModel q, UserModel company, {CustomerModel? customer}) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.plusJakartaSansRegular();
    final fontBold = await PdfGoogleFonts.plusJakartaSansBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (ctx) => [
          _buildQuotationHeader(company, font, fontBold),
          pw.SizedBox(height: 20),
          _buildQuotationInfo(q, font, fontBold, customer: customer),
          pw.SizedBox(height: 30),
          // Title - left aligned, bold
          pw.Text('Penawaran Harga',
              style: pw.TextStyle(font: fontBold, fontSize: 16, color: _black),
              textAlign: pw.TextAlign.left),
          pw.SizedBox(height: 12),
          _buildItemsTable(q.items, q.subtotal, q.taxAmount, q.taxPercent, q.total, font, fontBold),
          pw.SizedBox(height: 16),
          if (q.notes.isNotEmpty) _buildQuotationNotes(q.notes, font, fontBold),
          pw.SizedBox(height: 24),
        ],
      ),
    );

    final customerName = (customer?.name ?? q.customerName).replaceAll(RegExp(r'[^\w\s-]'), '').trim().replaceAll(RegExp(r'\s+'), '_');
    return _saveFile(pdf, 'Penawaran_${q.number.replaceAll('-', '_')}_$customerName');
  }

  // ---- INVOICE PDF ----
  static Future<File> generateInvoicePdf(
      InvoiceModel inv, UserModel company) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.plusJakartaSansRegular();
    final fontBold = await PdfGoogleFonts.plusJakartaSansBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (ctx) => [
          _buildHeader(company, font, fontBold),
          pw.SizedBox(height: 24),
          _buildInvoiceInfo(inv, font, fontBold),
          pw.SizedBox(height: 24),
          _buildItemsTable(inv.items, inv.subtotal, inv.taxAmount, inv.taxPercent, inv.total, font, fontBold),
          pw.SizedBox(height: 16),
          _buildPaymentSummary(inv, font, fontBold),
          pw.SizedBox(height: 24),
          if (inv.notes.isNotEmpty) _buildNotes(inv.notes, font, fontBold),
          pw.SizedBox(height: 32),
          _buildFooter(font),
        ],
      ),
    );

    final customerName = inv.customerName.replaceAll(RegExp(r'[^\w\s-]'), '').trim().replaceAll(RegExp(r'\s+'), '_');
    return _saveFile(pdf, 'Invoice_${inv.number.replaceAll('-', '_')}_$customerName');
  }

  static pw.Widget _buildQuotationHeader(UserModel c, pw.Font font, pw.Font fontBold) {
    return pw.Center(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          // Logo
          if (c.companyLogo.isNotEmpty)
            pw.Container(
              width: 120,
              height: 50,
              margin: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Image(
                pw.MemoryImage(File(c.companyLogo).readAsBytesSync()),
                fit: pw.BoxFit.contain,
              ),
            ),
          // Company name - bold and larger
          pw.Text(
            c.companyName.isNotEmpty ? c.companyName : c.name,
            style: pw.TextStyle(font: fontBold, fontSize: 20, color: _black),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 6),
          // Address
          if (c.companyAddress.isNotEmpty)
            pw.Text(
              c.companyAddress,
              style: pw.TextStyle(font: font, fontSize: 11, color: _gray),
              textAlign: pw.TextAlign.center,
            ),
          // Phone | Email
          if (c.companyPhone.isNotEmpty || c.email.isNotEmpty)
            pw.SizedBox(height: 2),
          if (c.companyPhone.isNotEmpty || c.email.isNotEmpty)
            pw.Text(
              [if (c.companyPhone.isNotEmpty) c.companyPhone, if (c.email.isNotEmpty) c.email].join(' | '),
              style: pw.TextStyle(font: font, fontSize: 11, color: _gray),
              textAlign: pw.TextAlign.center,
            ),
        ],
      ),
    );
  }

  static pw.Widget _buildHeader(UserModel c, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: _lightBlue,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                c.companyName.isNotEmpty ? c.companyName : c.name,
                style: pw.TextStyle(font: fontBold, fontSize: 20, color: _blue),
              ),
              if (c.companyAddress.isNotEmpty)
                pw.Text(c.companyAddress,
                    style: pw.TextStyle(font: font, fontSize: 10, color: _gray)),
              if (c.companyPhone.isNotEmpty)
                pw.Text(c.companyPhone,
                    style: pw.TextStyle(font: font, fontSize: 10, color: _gray)),
              pw.Text(c.email,
                  style: pw.TextStyle(font: font, fontSize: 10, color: _gray)),
            ],
          ),
          if (c.companyLogo.isNotEmpty)
            pw.Container(
              width: 60,
              height: 60,
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.ClipRRect(
                child: pw.Image(
                  pw.MemoryImage(File(c.companyLogo).readAsBytesSync()),
                  fit: pw.BoxFit.cover,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _buildQuotationInfo(
      QuotationModel q, pw.Font font, pw.Font fontBold, {CustomerModel? customer}) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Customer info (left) - wider
        pw.Expanded(
          flex: 3,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Kepada:',
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: _black)),
              pw.SizedBox(height: 6),
              // Customer name
              pw.Text(customer?.name ?? q.customerName,
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: _black)),
              // Customer address
              if (customer?.address.isNotEmpty ?? false)
                pw.Text(customer!.address,
                    style: pw.TextStyle(font: font, fontSize: 11, color: _black)),
              // Customer email and phone
              if (customer?.email.isNotEmpty ?? false)
                pw.Text(customer!.email,
                    style: pw.TextStyle(font: font, fontSize: 11, color: _gray)),
              if (customer?.phone.isNotEmpty ?? false)
                pw.Text(customer!.phone,
                    style: pw.TextStyle(font: font, fontSize: 11, color: _gray)),
            ],
          ),
        ),
        // Quotation details (right)
        pw.Expanded(
          flex: 2,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.SizedBox(height: 6),
              pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                      text: 'No. Penawaran: ',
                      style: pw.TextStyle(font: font, fontSize: 11, color: _black),
                    ),
                    pw.TextSpan(
                      text: q.number,
                      style: pw.TextStyle(font: fontBold, fontSize: 11, color: _black),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),
              pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                      text: 'Tanggal Terbit: ',
                      style: pw.TextStyle(font: font, fontSize: 11, color: _black),
                    ),
                    pw.TextSpan(
                      text: _fmtDate(q.date),
                      style: pw.TextStyle(font: fontBold, fontSize: 11, color: _black),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),
              pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                      text: 'Berlaku Sampai: ',
                      style: pw.TextStyle(font: font, fontSize: 11, color: _black),
                    ),
                    pw.TextSpan(
                      text: _fmtDate(q.validUntil),
                      style: pw.TextStyle(font: fontBold, fontSize: 11, color: _black),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildInvoiceInfo(
      InvoiceModel inv, pw.Font font, pw.Font fontBold) {
    final isPaid = inv.computedStatus == InvoiceStatus.paid;
    final isOverdue = inv.computedStatus == InvoiceStatus.overdue;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('INVOICE',
                  style: pw.TextStyle(font: fontBold, fontSize: 22, color: _blue)),
              pw.SizedBox(height: 4),
              pw.Text(inv.number,
                  style: pw.TextStyle(font: font, fontSize: 13, color: _gray)),
              pw.SizedBox(height: 8),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: isPaid ? _success : isOverdue ? _red : _blue,
                  borderRadius: pw.BorderRadius.circular(20),
                ),
                child: pw.Text(
                  inv.computedStatus.label,
                  style: pw.TextStyle(
                      font: fontBold, fontSize: 10, color: PdfColors.white),
                ),
              ),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _infoRow('Kepada', inv.customerName, font, fontBold),
            if (inv.customerAddress.isNotEmpty)
              _infoRow('Alamat', inv.customerAddress, font, fontBold),
            _infoRow('Tanggal', _fmtDate(inv.date), font, fontBold),
            _infoRow('Jatuh Tempo', _fmtDate(inv.dueDate), font, fontBold),
          ],
        ),
      ],
    );
  }

  static pw.Widget _infoRow(
      String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text('$label: ',
              style: pw.TextStyle(font: font, fontSize: 10, color: _gray)),
          pw.Text(value,
              style: pw.TextStyle(font: fontBold, fontSize: 10, color: _black)),
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable(
    List<LineItem> items,
    double subtotal,
    double taxAmount,
    double taxPercent,
    double total,
    pw.Font font,
    pw.Font fontBold,
  ) {
    final headerColor = PdfColor.fromHex('#F0F4F8');
    final borderColor = PdfColor.fromHex('#DDDDDD');
    final textDark = PdfColor.fromHex('#333333');
    
    return pw.Table(
      border: pw.TableBorder.all(color: borderColor, width: 1),
      columnWidths: {
        0: const pw.FlexColumnWidth(4),
        1: const pw.FixedColumnWidth(60),
        2: const pw.FixedColumnWidth(100),
        3: const pw.FixedColumnWidth(100),
      },
      children: [
        // Header row with gray background and dark text
        pw.TableRow(
          decoration: pw.BoxDecoration(color: headerColor),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(12),
              child: pw.Text('Deskripsi',
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: textDark)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(12),
              child: pw.Text('Qty',
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: textDark),
                  textAlign: pw.TextAlign.center),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(12),
              child: pw.Text('Harga',
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: textDark),
                  textAlign: pw.TextAlign.right),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(12),
              child: pw.Text('Total',
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: textDark),
                  textAlign: pw.TextAlign.right),
            ),
          ],
        ),
        // Data rows
        ...items.map((item) => pw.TableRow(
              decoration: pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: borderColor, width: 1)),
              ),
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(12),
                  child: pw.Text(item.description,
                      style: pw.TextStyle(font: font, fontSize: 11, color: textDark)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(12),
                  child: pw.Text(item.quantity.toString(),
                      style: pw.TextStyle(font: font, fontSize: 11, color: textDark),
                      textAlign: pw.TextAlign.center),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(12),
                  child: pw.Text(_fmtCurrency(item.unitPrice),
                      style: pw.TextStyle(font: font, fontSize: 11, color: textDark),
                      textAlign: pw.TextAlign.right),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(12),
                  child: pw.Text(_fmtCurrency(item.subtotal),
                      style: pw.TextStyle(font: font, fontSize: 11, color: textDark),
                      textAlign: pw.TextAlign.right),
                ),
              ],
            )),
      ],
    );
  }

  static pw.Widget _tableCell(
    String text, {
    required pw.Font font,
    bool isHeader = false,
    bool center = false,
    bool right = false,
    double padding = 10,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(padding),
      child: pw.Text(
        text,
        textAlign: center
            ? pw.TextAlign.center
            : right
                ? pw.TextAlign.right
                : pw.TextAlign.left,
        style: pw.TextStyle(
          font: font,
          fontSize: 11,
          color: isHeader ? PdfColors.white : _black,
        ),
      ),
    );
  }

  static pw.Widget _buildPaymentSummary(
      InvoiceModel inv, pw.Font font, pw.Font fontBold) {
    if (inv.payments.isEmpty) return pw.SizedBox();
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Riwayat Pembayaran',
              style: pw.TextStyle(font: fontBold, fontSize: 12, color: _black)),
          pw.SizedBox(height: 8),
          ...inv.payments.map((p) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('${_fmtDate(p.date)} - ${p.method}',
                        style: pw.TextStyle(font: font, fontSize: 10, color: _gray)),
                    pw.Text(_fmtCurrency(p.amount),
                        style: pw.TextStyle(font: fontBold, fontSize: 10, color: _success)),
                  ],
                ),
              )),
          pw.Divider(color: _border),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Sisa Tagihan',
                  style: pw.TextStyle(font: fontBold, fontSize: 12, color: _black)),
              pw.Text(_fmtCurrency(inv.remaining),
                  style: pw.TextStyle(font: fontBold, fontSize: 12, color: inv.remaining <= 0 ? _success : _red)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildQuotationNotes(
      String notes, pw.Font font, pw.Font fontBold) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 8),
        pw.Text('Note:',
            style: pw.TextStyle(font: fontBold, fontSize: 11, color: _black)),
        pw.SizedBox(height: 6),
        pw.Text(notes,
            style: pw.TextStyle(font: font, fontSize: 11, color: _black)),
      ],
    );
  }

  static pw.Widget _buildNotes(
      String notes, pw.Font font, pw.Font fontBold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _lightBlue,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Catatan',
              style: pw.TextStyle(font: fontBold, fontSize: 11, color: _blue)),
          pw.SizedBox(height: 4),
          pw.Text(notes,
              style: pw.TextStyle(font: font, fontSize: 10, color: _black)),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Font font) {
    return pw.Center(
      child: pw.Text(
        'Dokumen ini dibuat secara otomatis oleh BukuKu App',
        style: pw.TextStyle(font: font, fontSize: 9, color: _gray),
      ),
    );
  }

  static Future<File> _saveFile(pw.Document pdf, String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$name.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static Future<void> printDocument(File file) async {
    await Printing.layoutPdf(
      onLayout: (_) async => file.readAsBytes(),
    );
  }

  static Future<void> sharePdf(File file) async {
    await Printing.sharePdf(
      bytes: await file.readAsBytes(),
      filename: file.path.split('/').last,
    );
  }
}
