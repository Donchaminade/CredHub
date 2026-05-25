import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:moovmoney_refonte/services/preferences_service.dart';
import 'package:moovmoney_refonte/widgets/export/export_sheet.dart';
import 'package:provider/provider.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  Future<void> _changePin(BuildContext context) async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Changer le code'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentCtrl,
                decoration: const InputDecoration(labelText: 'Code actuel'),
                obscureText: true,
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.length != 6 ? '6 chiffres requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newCtrl,
                decoration: const InputDecoration(labelText: 'Nouveau code'),
                obscureText: true,
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.length != 6 ? '6 chiffres requis' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (ok != true || !context.mounted) return;

    final changed = await context.read<AppState>().changePin(
          currentPin: currentCtrl.text,
          newPin: newCtrl.text,
        );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(changed ? 'Code mis à jour' : 'Code actuel incorrect'),
      ),
    );
  }

  Future<void> _configureEmergency(BuildContext context) async {
    final numACtrl = TextEditingController();
    final numBCtrl = TextEditingController();
    final numAConfirmCtrl = TextEditingController();
    final numBConfirmCtrl = TextEditingController();
    final hintCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? dialogError;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('2e facteur — défi mathématique'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Choisissez deux nombres secrets (1–9999). Seule leur somme est enregistrée — utile si vous oubliez PIN et phrase.',
                    style: TextStyle(fontSize: 13, height: 1.35),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: numACtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'Nombre 1'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: numBCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'Nombre 2'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: numAConfirmCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'Confirmer 1'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: numBConfirmCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'Confirmer 2'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: hintCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Indice (optionnel)',
                      prefixIcon: Icon(Icons.lightbulb_outline_rounded),
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    Text(dialogError!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                final a = int.tryParse(numACtrl.text.trim());
                final b = int.tryParse(numBCtrl.text.trim());
                final a2 = int.tryParse(numAConfirmCtrl.text.trim());
                final b2 = int.tryParse(numBConfirmCtrl.text.trim());
                if (a == null || b == null || a < 1 || b < 1 || a > 9999 || b > 9999) {
                  setDialogState(() => dialogError = 'Deux nombres entre 1 et 9999');
                  return;
                }
                if (a != a2 || b != b2) {
                  setDialogState(() => dialogError = 'Les nombres ne correspondent pas');
                  return;
                }
                final err = await context.read<AppState>().updateEmergencyBackup(
                      secretNumberA: a,
                      secretNumberB: b,
                      hint: hintCtrl.text.trim().isEmpty ? null : hintCtrl.text.trim(),
                    );
                if (!ctx.mounted) return;
                if (err != null) {
                  setDialogState(() => dialogError = err);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    numACtrl.dispose();
    numBCtrl.dispose();
    numAConfirmCtrl.dispose();
    numBConfirmCtrl.dispose();
    hintCtrl.dispose();

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('2e facteur mis à jour — notez la nouvelle somme')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final count = state.total;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          'Paramètres',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: AppTheme.glassCard(),
          child: Column(
            children: [
              if (!state.deviceUnlockAvailable)
                ListTile(
                  leading: Icon(Icons.info_outline_rounded, color: Colors.orange.withValues(alpha: 0.9)),
                  title: const Text('Verrouillage du téléphone indisponible'),
                  subtitle: const Text(
                    'Aucun schéma, PIN ou empreinte sur cet appareil. '
                    'Votre code CredHub à 6 chiffres reste votre méthode de déverrouillage.',
                  ),
                  isThreeLine: true,
                )
              else
                Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Déverrouillage du téléphone'),
                      subtitle: Text(
                        state.deviceUnlockEnabled
                            ? 'Actif — ${state.deviceUnlockModeLabel}'
                            : 'Schéma, PIN ou empreinte selon votre appareil',
                      ),
                      value: state.deviceUnlockEnabled,
                      onChanged: (value) async {
                        if (value) {
                          final error = await state.setDeviceUnlockEnabled(true);
                          if (error != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(error),
                                duration: const Duration(seconds: 5),
                              ),
                            );
                          }
                        } else {
                          await state.setDeviceUnlockEnabled(false);
                        }
                      },
                      secondary: const Icon(Icons.phonelink_lock_rounded, color: AppTheme.primary),
                    ),
                    if (!state.deviceUnlockEnabled)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final error = await state.setDeviceUnlockEnabled(true);
                            if (!context.mounted) return;
                            if (error != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error),
                                  duration: const Duration(seconds: 5),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Déverrouillage du téléphone activé'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.verified_user_outlined),
                          label: const Text('Activer et valider maintenant'),
                        ),
                      ),
                  ],
                ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.pin_rounded, color: AppTheme.secondary),
                title: const Text('Changer le code PIN'),
                subtitle: const Text('Modifier votre code à 6 chiffres'),
                onTap: () => _changePin(context),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.key_rounded, color: AppTheme.accent),
                title: const Text('Récupération du code'),
                subtitle: const Text('Verrouille l\'app — utilisez « Code oublié »'),
                onTap: () {
                  state.lock();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Appuyez sur « Code oublié » sur l\'écran de verrouillage'),
                    ),
                  );
                },
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.lock_clock_rounded, color: AppTheme.secondary),
                title: const Text('Verrouiller l\'app'),
                subtitle: const Text('Efface la session en mémoire'),
                onTap: state.lock,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: AppTheme.glassCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  'Récupération d\'urgence',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 4),
              ListTile(
                leading: const Icon(Icons.calculate_rounded, color: AppTheme.primary),
                title: Text(state.hasEmergencyBackup ? '2e facteur actif' : 'Configurer le 2e facteur'),
                subtitle: Text(
                  state.hasEmergencyBackup
                      ? (state.emergencyHint != null && state.emergencyHint!.isNotEmpty
                          ? 'Indice : ${state.emergencyHint}'
                          : 'Défi mathématique — somme de deux nombres secrets')
                      : 'Gratuit, hors ligne — si PIN et phrase sont oubliés',
                ),
                isThreeLine: state.emergencyHint != null && state.emergencyHint!.isNotEmpty,
                onTap: () => _configureEmergency(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: AppTheme.glassCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  'Sauvegarde & export',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.upload_file_rounded, color: AppTheme.primary),
                title: const Text('Exporter mes identifiants'),
                subtitle: Text('PDF, Excel, CSV, JSON — $count enregistrement(s)'),
                onTap: count == 0
                    ? null
                    : () => showExportSheet(context),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined, color: AppTheme.accent),
                title: const Text('Rappel d\'export'),
                subtitle: Text(
                  state.exportReminderDisabled
                      ? 'Désactivé'
                      : 'Alerte à partir de ${state.exportReminderThreshold} identifiants (actuellement : $count)',
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PreferencesService.thresholdPresets.map((value) {
                    final selected = state.exportReminderThreshold == value;
                    return ChoiceChip(
                      label: Text('$value'),
                      selected: selected,
                      onSelected: state.exportReminderDisabled
                          ? null
                          : (_) => state.setExportReminderThreshold(value),
                    );
                  }).toList(),
                ),
              ),
              SwitchListTile(
                title: const Text('Activer les rappels'),
                subtitle: const Text('Recommande un export si le seuil est dépassé'),
                value: !state.exportReminderDisabled,
                onChanged: (v) => state.setExportReminderDisabled(!v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: AppTheme.glassCard(),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppTheme.accent),
                title: const Text('CredHub'),
                subtitle: const Text('v1.1.0 — Coffre-fort local chiffré'),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: Icon(Icons.storage_rounded, color: Colors.green.withValues(alpha: 0.8)),
                title: const Text('Stockage local Hive'),
                subtitle: const Text('Données chiffrées AES sur l\'appareil'),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: Icon(Icons.restore_rounded, color: Colors.orange.withValues(alpha: 0.9)),
                title: const Text('Récupération sans perte'),
                subtitle: const Text('La phrase secrète préserve tous vos identifiants'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
