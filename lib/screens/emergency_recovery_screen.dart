import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:provider/provider.dart';

enum _EmergencyStep { sum, newPin, confirmPin, newRecovery, confirmRecovery, newNumbers }

/// Récupération si PIN + phrase oubliés : 2e facteur par somme de deux nombres secrets.
class EmergencyRecoveryScreen extends StatefulWidget {
  const EmergencyRecoveryScreen({super.key});

  @override
  State<EmergencyRecoveryScreen> createState() => _EmergencyRecoveryScreenState();
}

class _EmergencyRecoveryScreenState extends State<EmergencyRecoveryScreen> {
  _EmergencyStep _step = _EmergencyStep.sum;
  final _sumCtrl = TextEditingController();
  final _recoveryCtrl = TextEditingController();
  final _recoveryConfirmCtrl = TextEditingController();
  final _numACtrl = TextEditingController();
  final _numBCtrl = TextEditingController();
  final _numAConfirmCtrl = TextEditingController();
  final _numBConfirmCtrl = TextEditingController();
  final _hintCtrl = TextEditingController();

  String _newPin = '';
  String? _confirmedPin;
  int? _verifiedSum;
  String? _error;
  bool _saving = false;

  static const _pinLength = 6;

  @override
  void dispose() {
    _sumCtrl.dispose();
    _recoveryCtrl.dispose();
    _recoveryConfirmCtrl.dispose();
    _numACtrl.dispose();
    _numBCtrl.dispose();
    _numAConfirmCtrl.dispose();
    _numBConfirmCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifySum() async {
    final sum = int.tryParse(_sumCtrl.text.trim());
    if (sum == null) {
      setState(() => _error = 'Entrez un nombre valide');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final ok = await context.read<AppState>().tryEmergencyUnlock(sum);

    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) {
        _verifiedSum = sum;
        _step = _EmergencyStep.newPin;
        _newPin = '';
        _error = null;
      } else {
        _error = 'Somme incorrecte ou 2e facteur non configuré';
      }
    });
  }

  void _onPinDigit(String digit) {
    if (_newPin.length >= _pinLength) return;
    setState(() {
      _newPin += digit;
      _error = null;
    });
    if (_newPin.length == _pinLength) _handlePinStep();
  }

  void _handlePinStep() {
    if (_step == _EmergencyStep.newPin) {
      setState(() {
        _confirmedPin = _newPin;
        _newPin = '';
        _step = _EmergencyStep.confirmPin;
      });
      return;
    }
    if (_step == _EmergencyStep.confirmPin) {
      if (_confirmedPin != _newPin) {
        setState(() {
          _error = 'Les codes ne correspondent pas';
          _newPin = '';
          _step = _EmergencyStep.newPin;
          _confirmedPin = null;
        });
        return;
      }
      setState(() {
        _step = _EmergencyStep.newRecovery;
        _error = null;
      });
    }
  }

  Future<void> _finishRecovery() async {
    final phrase = _recoveryCtrl.text.trim();
    final confirm = _recoveryConfirmCtrl.text.trim();
    final a = int.tryParse(_numACtrl.text.trim());
    final b = int.tryParse(_numBCtrl.text.trim());
    final a2 = int.tryParse(_numAConfirmCtrl.text.trim());
    final b2 = int.tryParse(_numBConfirmCtrl.text.trim());

    if (phrase.length < 8) {
      setState(() => _error = 'Phrase min. 8 caractères');
      return;
    }
    if (phrase != confirm) {
      setState(() => _error = 'Les phrases ne correspondent pas');
      return;
    }
    if (a == null || b == null || a < 1 || b < 1 || a > 9999 || b > 9999) {
      setState(() => _error = 'Choisissez deux nombres entre 1 et 9999');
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

    final error = await context.read<AppState>().completeEmergencyRecovery(
          verifiedSum: _verifiedSum!,
          newPin: _confirmedPin!,
          newRecoveryPhrase: phrase,
          secretNumberA: a,
          secretNumberB: b,
          hint: _hintCtrl.text.trim().isEmpty ? null : _hintCtrl.text.trim(),
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Accès rétabli — vos identifiants sont conservés'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.hasEmergencyBackup) {
      return Scaffold(
        appBar: AppBar(title: const Text('Récupération d\'urgence')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.orangeAccent),
              const SizedBox(height: 16),
              const Text(
                '2e facteur non configuré',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ce compte n\'a pas de défi mathématique d\'urgence. '
                'Utilisez votre phrase de récupération ou contactez le support si vous l\'avez notée ailleurs.',
                style: TextStyle(color: Colors.white60, height: 1.4),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Récupération d\'urgence'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildStep(context),
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context) {
    return switch (_step) {
      _EmergencyStep.sum => _buildSumStep(),
      _EmergencyStep.newPin || _EmergencyStep.confirmPin => _buildPinStep(),
      _EmergencyStep.newRecovery || _EmergencyStep.confirmRecovery => _buildRecoveryStep(),
      _EmergencyStep.newNumbers => _buildNumbersStep(),
    };
  }

  Widget _buildSumStep() {
    final hint = context.watch<AppState>().emergencyHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.glassCard().copyWith(
            color: AppTheme.primary.withValues(alpha: 0.12),
          ),
          child: const Row(
            children: [
              Icon(Icons.calculate_rounded, color: AppTheme.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '2e facteur gratuit : entrez la somme des deux nombres secrets que vous aviez définis à la création du compte.',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        if (hint != null && hint.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: AppTheme.glassCard(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Indice : $hint', style: const TextStyle(fontSize: 13, height: 1.35)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        TextField(
          controller: _sumCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Somme de vos deux nombres',
            hintText: 'Ex: si vos nombres sont 12 et 30 → 42',
            prefixIcon: Icon(Icons.pin_rounded),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
        const Spacer(),
        FilledButton(
          onPressed: _saving ? null : _verifySum,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: _saving
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Vérifier'),
        ),
      ],
    );
  }

  Widget _buildPinStep() {
    final isConfirm = _step == _EmergencyStep.confirmPin;
    return Column(
      children: [
        Text(
          isConfirm ? 'Confirmez le nouveau code' : 'Nouveau code CredHub',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_pinLength, (i) {
            final filled = i < _newPin.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: filled ? 16 : 12,
              height: filled ? 16 : 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? AppTheme.primary : Colors.white24,
              ),
            );
          }),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
        const Spacer(),
        _PinGrid(onDigit: _onPinDigit, onBack: () {
          if (_newPin.isNotEmpty) setState(() => _newPin = _newPin.substring(0, _newPin.length - 1));
        }),
      ],
    );
  }

  Widget _buildRecoveryStep() {
    final isConfirm = _step == _EmergencyStep.confirmRecovery;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isConfirm ? 'Confirmez la phrase' : 'Nouvelle phrase de récupération',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: isConfirm ? _recoveryConfirmCtrl : _recoveryCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: isConfirm ? 'Confirmer' : 'Phrase secrète',
            prefixIcon: const Icon(Icons.security_rounded),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
        const Spacer(),
        FilledButton(
          onPressed: () {
            if (!isConfirm) {
              if (_recoveryCtrl.text.trim().length < 8) {
                setState(() => _error = 'Minimum 8 caractères');
                return;
              }
              setState(() {
                _step = _EmergencyStep.confirmRecovery;
                _error = null;
              });
            } else {
              if (_recoveryCtrl.text.trim() != _recoveryConfirmCtrl.text.trim()) {
                setState(() => _error = 'Les phrases ne correspondent pas');
                return;
              }
              setState(() {
                _step = _EmergencyStep.newNumbers;
                _error = null;
              });
            }
          },
          child: const Text('Continuer'),
        ),
      ],
    );
  }

  Widget _buildNumbersStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Nouveau défi mathématique',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Choisissez deux nombres faciles à retenir (ex: jour + mois de naissance). '
          'Seule la somme est utilisée — les nombres ne sont jamais stockés.',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
        const SizedBox(height: 16),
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
                decoration: const InputDecoration(labelText: 'Confirmer nombre 1'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _numBConfirmCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Confirmer nombre 2'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _hintCtrl,
          decoration: const InputDecoration(
            labelText: 'Indice personnel (optionnel)',
            hintText: 'Ex: jour + mois — visible uniquement par vous',
            prefixIcon: Icon(Icons.lightbulb_outline_rounded),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
        const Spacer(),
        FilledButton(
          onPressed: _saving ? null : _finishRecovery,
          child: _saving
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Rétablir mon coffre'),
        ),
      ],
    );
  }
}

class _PinGrid extends StatelessWidget {
  const _PinGrid({required this.onDigit, required this.onBack});

  final ValueChanged<String> onDigit;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', 'del'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.map((k) {
                if (k.isEmpty) return const SizedBox(width: 72, height: 72);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: Material(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => k == 'del' ? onBack() : onDigit(k),
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: k == 'del'
                              ? const Icon(Icons.backspace_outlined)
                              : Text(k, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
