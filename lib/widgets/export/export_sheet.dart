import 'package:flutter/material.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:moovmoney_refonte/services/export_service.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> showExportSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.cardDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _ExportSheetBody(),
  );
}

class _ExportSheetBody extends StatefulWidget {
  const _ExportSheetBody();

  @override
  State<_ExportSheetBody> createState() => _ExportSheetBodyState();
}

class _ExportSheetBodyState extends State<_ExportSheetBody> {
  ExportFormat? _exporting;
  String? _error;

  Future<void> _export(ExportFormat format) async {
    setState(() {
      _exporting = format;
      _error = null;
    });

    try {
      final state = context.read<AppState>();
      final file = await state.exportCredentials(format);
      if (!mounted) return;
      Navigator.pop(context);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: _mimeType(format))],
        subject: 'CredHub — sauvegarde identifiants',
        text: 'Export CredHub (${format.label}) — fichier confidentiel',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _exporting = null;
        });
      }
    }
  }

  String _mimeType(ExportFormat format) => switch (format) {
        ExportFormat.pdf => 'application/pdf',
        ExportFormat.excel =>
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ExportFormat.csv => 'text/csv',
        ExportFormat.json => 'application/json',
      };

  @override
  Widget build(BuildContext context) {
    final count = context.watch<AppState>().total;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.paddingOf(context).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Exporter mes données',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '$count identifiant(s) — sauvegardez une copie hors du téléphone',
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Fichier non chiffré. Stockez-le dans un cloud sécurisé ou une clé USB.',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final format in ExportFormat.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: AppTheme.surfaceDark,
                leading: Icon(_iconFor(format), color: AppTheme.primary),
                title: Text('Export ${format.label}'),
                subtitle: Text('.${format.extension} — ${_hint(format)}'),
                trailing: _exporting == format
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: _exporting != null ? null : () => _export(format),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  IconData _iconFor(ExportFormat f) => switch (f) {
        ExportFormat.pdf => Icons.picture_as_pdf_rounded,
        ExportFormat.excel => Icons.table_chart_rounded,
        ExportFormat.csv => Icons.grid_on_rounded,
        ExportFormat.json => Icons.data_object_rounded,
      };

  String _hint(ExportFormat f) => switch (f) {
        ExportFormat.pdf => 'Lecture & impression',
        ExportFormat.excel => 'Tableur Excel / LibreOffice',
        ExportFormat.csv => 'Universel, léger',
        ExportFormat.json => 'Sauvegarde technique',
      };
}
