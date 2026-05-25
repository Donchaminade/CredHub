import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/screens/emergency_recovery_screen.dart';
import 'package:moovmoney_refonte/screens/lock_screen.dart';
import 'package:provider/provider.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';

enum _RecoveryStep { phrase, newPin, confirmPin }

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  _RecoveryStep _step = _RecoveryStep.phrase;
  final _phraseCtrl = TextEditingController();
  String _newPin = '';
  String? _confirmedPin;
  String? _error;

  static const _pinLength = 6;

  @override
  void dispose() {
    _phraseCtrl.dispose();
    super.dispose();
  }

  Future<void> _validatePhrase() async {
    final phrase = _phraseCtrl.text.trim();
    if (phrase.length < 8) {
      setState(() => _error = 'Phrase trop courte (min. 8 caractères)');
      return;
    }
    setState(() {
      _step = _RecoveryStep.newPin;
      _error = null;
    });
  }

  Future<void> _submitNewPin(AppState state) async {
    if (_newPin.length < _pinLength) return;

    if (_step == _RecoveryStep.newPin) {
      setState(() {
        _confirmedPin = _newPin;
        _newPin = '';
        _step = _RecoveryStep.confirmPin;
        _error = null;
      });
      return;
    }

    if (_confirmedPin != _newPin) {
      setState(() {
        _error = 'Les codes ne correspondent pas';
        _confirmedPin = null;
        _newPin = '';
        _step = _RecoveryStep.newPin;
      });
      return;
    }

    final ok = await state.resetPinWithRecovery(
      recoveryPhrase: _phraseCtrl.text.trim(),
      newPin: _newPin,
    );

    if (!mounted) return;

    if (ok) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code réinitialisé — vos données sont intactes')),
      );
      return;
    }

    setState(() {
      _error = 'Phrase de récupération incorrecte';
      _step = _RecoveryStep.phrase;
      _newPin = '';
    });
  }

  void _onPinDigit(String digit) {
    if (_newPin.length >= _pinLength) return;
    setState(() {
      _newPin += digit;
      _error = null;
    });
    if (_newPin.length == _pinLength) {
      _submitNewPin(context.read<AppState>());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Récupération'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: switch (_step) {
            _RecoveryStep.phrase => _buildPhraseStep(context),
            _RecoveryStep.newPin || _RecoveryStep.confirmPin => _buildPinStep(context),
          },
        ),
      ),
    );
  }

  Widget _buildPhraseStep(BuildContext context) {
    final hasEmergency = context.watch<AppState>().hasEmergencyBackup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.key_rounded, size: 56, color: AppTheme.primary),
        const SizedBox(height: 20),
        Text(
          'Phrase de récupération',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Entrez votre phrase secrète pour définir un nouveau code sans perdre vos identifiants.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white60),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        TextField(
          controller: _phraseCtrl,
          decoration: const InputDecoration(
            labelText: 'Phrase de récupération',
            prefixIcon: Icon(Icons.security_rounded),
            hintText: 'Ex: mon-chien-sappelle-rex-2024',
          ),
          obscureText: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _validatePhrase(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center)
              .animate()
              .shake(),
        ],
        const Spacer(),
        FilledButton(
          onPressed: _validatePhrase,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: const Text('Continuer'),
        ),
        if (hasEmergency) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EmergencyRecoveryScreen()),
              );
            },
            child: const Text('Phrase oubliée aussi ? Défi mathématique (2e facteur)'),
          ),
        ],
      ],
    );
  }

  Widget _buildPinStep(BuildContext context) {
    final isConfirm = _step == _RecoveryStep.confirmPin;

    return Column(
      children: [
        const Spacer(),
        Icon(Icons.lock_reset_rounded, size: 56, color: AppTheme.secondary),
        const SizedBox(height: 20),
        Text(
          isConfirm ? 'Confirmez le nouveau code' : 'Nouveau code à 6 chiffres',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        PinDots(length: _newPin.length, maxLength: _pinLength),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)).animate().shake(),
        ],
        const Spacer(),
        PinPad(
          onDigit: _onPinDigit,
          onBackspace: () {
            if (_newPin.isNotEmpty) {
              setState(() => _newPin = _newPin.substring(0, _newPin.length - 1));
            }
          },
        ),
      ],
    );
  }
}
