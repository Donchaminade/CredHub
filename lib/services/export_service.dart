import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:moovmoney_refonte/models/credential.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ExportFormat {
  pdf('PDF', 'pdf'),
  excel('Excel', 'xlsx'),
  csv('CSV', 'csv'),
  json('JSON', 'json');

  const ExportFormat(this.label, this.extension);
  final String label;
  final String extension;
}

class ExportService {
  final _dateFmt = DateFormat('dd/MM/yyyy HH:mm');

  Future<File> export(List<Credential> credentials, ExportFormat format) async {
    if (credentials.isEmpty) {
      throw StateError('Aucun identifiant à exporter');
    }

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'credhub_export_$stamp.${format.extension}';
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');

    switch (format) {
      case ExportFormat.csv:
        await file.writeAsString(_buildCsv(credentials), encoding: utf8);
      case ExportFormat.json:
        await file.writeAsString(
          const JsonEncoder.withIndent('  ').convert(
            credentials.map((c) => c.toJson()).toList(),
          ),
          encoding: utf8,
        );
      case ExportFormat.excel:
        final bytes = _buildExcel(credentials);
        await file.writeAsBytes(bytes);
      case ExportFormat.pdf:
        final bytes = await _buildPdf(credentials);
        await file.writeAsBytes(bytes);
    }

    return file;
  }

  String _buildCsv(List<Credential> credentials) {
    const header = [
      'Projet',
      'Plateforme',
      'Email',
      'Mot de passe',
      'Utilisateur',
      'URL',
      'Dossier stockage',
      'Notes',
      'Créé le',
      'Modifié le',
    ];
    final rows = credentials.map((c) => [
          _escapeCsv(c.projectName),
          _escapeCsv(c.platformLabel),
          _escapeCsv(c.email),
          _escapeCsv(c.password),
          _escapeCsv(c.username ?? ''),
          _escapeCsv(c.url ?? ''),
          _escapeCsv(c.storageFolder ?? ''),
          _escapeCsv(c.notes ?? ''),
          _escapeCsv(_dateFmt.format(c.createdAt)),
          _escapeCsv(_dateFmt.format(c.updatedAt)),
        ]);
    return [header.join(';'), ...rows.map((r) => r.join(';'))].join('\n');
  }

  String _escapeCsv(String value) {
    if (value.contains(';') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  List<int> _buildExcel(List<Credential> credentials) {
    final book = Excel.createExcel();
    final sheet = book['CredHub'];
    book.delete('Sheet1');

    final headers = [
      'Projet',
      'Plateforme',
      'Email',
      'Mot de passe',
      'Utilisateur',
      'URL',
      'Dossier stockage',
      'Notes',
      'Créé le',
      'Modifié le',
    ];

    for (var col = 0; col < headers.length; col++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).value =
          TextCellValue(headers[col]);
    }

    for (var row = 0; row < credentials.length; row++) {
      final c = credentials[row];
      final values = [
        c.projectName,
        c.platformLabel,
        c.email,
        c.password,
        c.username ?? '',
        c.url ?? '',
        c.storageFolder ?? '',
        c.notes ?? '',
        _dateFmt.format(c.createdAt),
        _dateFmt.format(c.updatedAt),
      ];
      for (var col = 0; col < values.length; col++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row + 1)).value =
            TextCellValue(values[col]);
      }
    }

    return book.encode()!;
  }

  Future<List<int>> _buildPdf(List<Credential> credentials) async {
    final doc = pw.Document();
    final generated = _dateFmt.format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('CredHub — Export sécurisé', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('Généré le $generated • ${credentials.length} identifiant(s)',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber50,
                border: pw.Border.all(color: PdfColors.amber800),
              ),
              child: pw.Text(
                'CONFIDENTIEL — Conservez ce fichier en lieu sûr. Ne le partagez pas.',
                style: pw.TextStyle(fontSize: 9, color: PdfColors.amber900),
              ),
            ),
            pw.SizedBox(height: 12),
          ],
        ),
        build: (context) => [
          pw.TableHelper.fromTextArray(
            headers: ['Projet', 'Plateforme', 'Email', 'Mot de passe', 'URL', 'Dossier'],
            data: credentials
                .map(
                  (c) => [
                    c.projectName,
                    c.platformLabel,
                    c.email,
                    c.password,
                    c.url ?? '—',
                    c.storageFolder ?? '—',
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellHeight: 22,
          ),
        ],
      ),
    );

    return doc.save();
  }
}
