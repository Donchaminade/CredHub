import 'package:flutter/material.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:moovmoney_refonte/widgets/export/export_sheet.dart';
import 'package:provider/provider.dart';

enum ExportReminderAction { exportNow, snooze, disable }

Future<ExportReminderAction?> showExportReminderDialog(BuildContext context) {
  final state = context.read<AppState>();
  final count = state.total;
  final threshold = state.exportReminderThreshold;

  return showDialog<ExportReminderAction>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.cloud_upload_rounded, color: Colors.orangeAccent),
          SizedBox(width: 10),
          Expanded(child: Text('Sauvegarde recommandée')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vous avez $count identifiant(s) (seuil : $threshold). '
            'En cas de perte du téléphone, exportez une copie PDF, Excel ou CSV.',
            style: const TextStyle(height: 1.4),
          ),
          const SizedBox(height: 12),
          Text(
            'Modifiez ce seuil dans Réglages → Sauvegarde & export.',
            style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, ExportReminderAction.disable),
          child: const Text('Ne plus demander'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, ExportReminderAction.snooze),
          child: const Text('Plus tard'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ExportReminderAction.exportNow),
          child: const Text('Exporter'),
        ),
      ],
    ),
  );
}

Future<void> handleExportReminderIfNeeded(BuildContext context) async {
  final state = context.read<AppState>();
  if (!state.shouldShowExportReminder) return;

  final action = await showExportReminderDialog(context);
  if (!context.mounted || action == null) return;

  switch (action) {
    case ExportReminderAction.exportNow:
      await showExportSheet(context);
    case ExportReminderAction.snooze:
      await state.snoozeExportReminder();
    case ExportReminderAction.disable:
      await state.setExportReminderDisabled(true);
  }
}
