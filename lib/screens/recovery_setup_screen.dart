import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';

/// Écran affiché après migration legacy : phrase + 2e facteur.
class RecoverySetupScreen extends StatefulWidget {
  const RecoverySetupScreen({super.key, required this.pin});

  final String pin;

  @override
  State<RecoverySetupScreen> createState() => _RecoverySetupScreenState();
}

class _RecoverySetupScreenState extends State<RecoverySetupScreen> {
  final _phraseCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _numACtrl = TextEditingController();
  final _numBCtrl = TextEditingController();
  final _numAConfirmCtrl = TextEditingController();
  final _numBConfirmCtrl = TextEditingController();
  final _hintCtrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _phraseCtrl.dispose();
    _confirmCtrl.dispose();
    _numACtrl.dispose();
    _numBCtrl.dispose();
    _numAConfirmCtrl.dispose();
    _numBConfirmCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final phrase = _phraseCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();

    if (phrase.length < 8) {
      setState(() => _error = 'Minimum 8 caractères');
      return;
    }
    if (phrase != confirm) {
      setState(() => _error = 'Les phrases ne correspondent pas');
      return;
    }

    final a = int.tryParse(_numACtrl.text.trim());
    final b = int.tryParse(_numBCtrl.text.trim());
    final a2 = int.tryParse(_numAConfirmCtrl.text.trim());
    final b2 = int.tryParse(_numBConfirmCtrl.text.trim());
    if (a == null || b == null || a < 1 || b < 1 || a > 9999 || b > 9999) {
      setState(() => _error = 'Deux nombres entre 1 et 9999');
      return;
    }
    if (a != a2 || b != b2) {
      setState(() => _error = 'Les nombres ne correspondent pas');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    await context.read<AppState>().setupVault(
          pin: widget.pin,
          recoveryPhrase: phrase,
          emergencySum: a + b,
          emergencyHint: _hintCtrl.text.trim().isEmpty ? null : _hintCtrl.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.glassCard().copyWith(
                  color: AppTheme.accent.withValues(alpha: 0.12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppTheme.accent),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Dernière étape : créez une phrase de récupération pour sécuriser vos données localement.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Phrase de récupération',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Elle permet de réinitialiser votre code si vous l\'oubliez, sans perdre vos identifiants.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white60),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _phraseCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phrase secrète',
                  prefixIcon: Icon(Icons.security_rounded),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _confirmCtrl,
                decoration: const InputDecoration(
                  labelText: 'Confirmer la phrase',
                  prefixIcon: Icon(Icons.verified_user_outlined),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 20),
              const Text(
                '2e facteur — défi mathématique',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choisissez deux nombres secrets. Seule leur somme sera utilisée si vous oubliez tout.',
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _numACtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Nombre 1'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _numBCtrl,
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
                    child: TextField(
                      controller: _numAConfirmCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Confirmer 1'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _numBConfirmCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Confirmer 2'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _hintCtrl,
                decoration: const InputDecoration(
                  labelText: 'Indice (optionnel)',
                  prefixIcon: Icon(Icons.lightbulb_outline_rounded),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const Spacer(),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: _saving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Sécuriser mon coffre'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
