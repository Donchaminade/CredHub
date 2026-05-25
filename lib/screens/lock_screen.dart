import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/screens/emergency_recovery_screen.dart';
import 'package:moovmoney_refonte/screens/recovery_screen.dart';
import 'package:provider/provider.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';

class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onDeviceUnlock,
    this.showDeviceUnlock = false,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onDeviceUnlock;
  final bool showDeviceUnlock;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          [showDeviceUnlock ? 'device' : '', '0', 'del'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.map((key) {
                if (key.isEmpty) {
                  return const SizedBox(width: 80, height: 80);
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _PinKey(
                    label: key,
                    onTap: () {
                      if (key == 'del') {
                        onBackspace();
                      } else if (key == 'device') {
                        onDeviceUnlock?.call();
                      } else {
                        onDigit(key);
                      }
                    },
                    icon: key == 'del'
                        ? Icons.backspace_outlined
                        : key == 'device'
                            ? Icons.phonelink_lock_rounded
                            : null,
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 80,
          height: 80,
          child: Center(
            child: icon != null
                ? Icon(icon, color: AppTheme.primary, size: 28)
                : Text(
                    label,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ),
    );
  }
}

class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, this.maxLength = 6});

  final int length;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(maxLength, (i) {
        final filled = i < length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: filled ? 16 : 12,
          height: filled ? 16 : 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? AppTheme.primary : Colors.white.withValues(alpha: 0.15),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

enum _SetupStep { pin, pinConfirm, recovery, recoveryConfirm, emergency }

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.isSetup});

  final bool isSetup;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _storedPin;
  _SetupStep _setupStep = _SetupStep.pin;
  final _recoveryCtrl = TextEditingController();
  final _recoveryConfirmCtrl = TextEditingController();
  final _numACtrl = TextEditingController();
  final _numBCtrl = TextEditingController();
  final _numAConfirmCtrl = TextEditingController();
  final _numBConfirmCtrl = TextEditingController();
  final _hintCtrl = TextEditingController();
  String? _error;
  bool _deviceUnlockActivated = false;
  bool _activatingDeviceUnlock = false;
  bool _obscureRecovery = true;

  static const _pinLength = 6;

  @override
  void dispose() {
    _recoveryCtrl.dispose();
    _recoveryConfirmCtrl.dispose();
    _numACtrl.dispose();
    _numBCtrl.dispose();
    _numAConfirmCtrl.dispose();
    _numBConfirmCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  void _resetSetup() {
    setState(() {
      _pin = '';
      _storedPin = null;
      _setupStep = _SetupStep.pin;
      _recoveryCtrl.clear();
      _recoveryConfirmCtrl.clear();
      _numACtrl.clear();
      _numBCtrl.clear();
      _numAConfirmCtrl.clear();
      _numBConfirmCtrl.clear();
      _hintCtrl.clear();
      _error = null;
      _deviceUnlockActivated = false;
    });
  }

  Future<void> _activateDeviceUnlock(AppState state) async {
    setState(() {
      _activatingDeviceUnlock = true;
      _error = null;
    });

    final result = await state.validateDeviceUnlockActivation();

    if (!mounted) return;
    setState(() {
      _activatingDeviceUnlock = false;
      _deviceUnlockActivated = result.success;
      if (!result.success) {
        _error = result.message ??
            'Activation annulée. Configurez un schéma, PIN ou empreinte dans les réglages du téléphone.';
      }
    });
  }

  Future<void> _completeSetup(AppState state) async {
    final phrase = _recoveryCtrl.text.trim();
    final confirm = _recoveryConfirmCtrl.text.trim();

    if (phrase.length < 8) {
      setState(() => _error = 'Minimum 8 caractères pour la phrase');
      return;
    }
    if (phrase != confirm) {
      setState(() => _error = 'Les phrases ne correspondent pas');
      return;
    }

    setState(() {
      _setupStep = _SetupStep.emergency;
      _error = null;
    });
  }

  Future<void> _finalizeSetup(AppState state) async {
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

    await state.setupVault(
      pin: _storedPin!,
      recoveryPhrase: _recoveryCtrl.text.trim(),
      enableDeviceUnlock: _deviceUnlockActivated,
      emergencySum: a + b,
      emergencyHint: _hintCtrl.text.trim().isEmpty ? null : _hintCtrl.text.trim(),
    );

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Coffre sécurisé'),
        content: Text(
          'Conservez :\n'
          '• Votre phrase de récupération\n'
          '• La somme de vos deux nombres secrets (${a + b})'
          '${_hintCtrl.text.trim().isNotEmpty ? '\n• Indice : ${_hintCtrl.text.trim()}' : ''}',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Compris')),
        ],
      ),
    );
  }

  Future<void> _submitPin(AppState state) async {
    if (_pin.length < _pinLength) return;

    if (widget.isSetup) {
      switch (_setupStep) {
        case _SetupStep.pin:
          setState(() {
            _storedPin = _pin;
            _pin = '';
            _setupStep = _SetupStep.pinConfirm;
            _error = null;
          });
          return;
        case _SetupStep.pinConfirm:
          if (_storedPin != _pin) {
            setState(() {
              _error = 'Les codes ne correspondent pas';
              _storedPin = null;
              _pin = '';
              _setupStep = _SetupStep.pin;
            });
            return;
          }
          setState(() {
            _pin = '';
            _setupStep = _SetupStep.recovery;
            _error = null;
          });
          return;
        case _SetupStep.recovery:
        case _SetupStep.recoveryConfirm:
        case _SetupStep.emergency:
          return;
      }
    }

    final ok = await state.unlockWithPin(_pin);
    if (!ok && mounted) {
      setState(() {
        _error = 'Code incorrect';
        _pin = '';
      });
    }
  }

  void _onDigit(String digit) {
    if (_setupStep == _SetupStep.recovery || _setupStep == _SetupStep.recoveryConfirm) return;
    if (_pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });

    if (_pin.length == _pinLength) {
      _submitPin(context.read<AppState>());
    }
  }

  String get _title {
    if (!widget.isSetup) return 'Déverrouiller CredHub';
    return switch (_setupStep) {
      _SetupStep.pin => 'Créez votre code',
      _SetupStep.pinConfirm => 'Confirmez votre code',
      _SetupStep.recovery => 'Phrase de récupération',
      _SetupStep.recoveryConfirm => 'Confirmez la phrase',
      _SetupStep.emergency => '2e facteur — défi mathématique',
    };
  }

  String get _subtitle {
    if (!widget.isSetup) {
      final state = context.watch<AppState>();
      if (!state.deviceUnlockAvailable) {
        return 'Aucun verrouillage sur le téléphone — utilisez votre code CredHub';
      }
      if (!state.deviceUnlockEnabled) {
        return 'Entrez votre code CredHub à 6 chiffres';
      }
      return 'Entrez votre code ou le verrouillage du téléphone';
    }
    return switch (_setupStep) {
      _SetupStep.pin || _SetupStep.pinConfirm => 'Code à 6 chiffres pour protéger vos identifiants',
      _SetupStep.recovery || _SetupStep.recoveryConfirm =>
        'Permet de réinitialiser le code sans perdre vos données',
      _SetupStep.emergency =>
        'Si vous oubliez tout : entrez la somme de ces deux nombres (gratuit, hors ligne)',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isRecoveryStep =
        widget.isSetup && (_setupStep == _SetupStep.recovery || _setupStep == _SetupStep.recoveryConfirm);
    final isEmergencyStep = widget.isSetup && _setupStep == _SetupStep.emergency;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Icon(
                        widget.isSetup
                            ? (_setupStep == _SetupStep.emergency
                                ? Icons.calculate_rounded
                                : Icons.shield_outlined)
                            : Icons.lock_outline_rounded,
                        size: 56,
                        color: AppTheme.primary,
                      ).animate().scale(curve: Curves.easeOutBack),
                      const SizedBox(height: 16),
                      Text(
                        _title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _subtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white60),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      if (isRecoveryStep) ...[
                TextField(
                  controller: _recoveryCtrl,
                  obscureText: _obscureRecovery,
                  decoration: InputDecoration(
                    labelText: 'Phrase secrète (min. 8 car.)',
                    prefixIcon: const Icon(Icons.security_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureRecovery ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscureRecovery = !_obscureRecovery),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _recoveryConfirmCtrl,
                  obscureText: _obscureRecovery,
                  decoration: const InputDecoration(
                    labelText: 'Confirmer la phrase',
                    prefixIcon: Icon(Icons.verified_user_outlined),
                  ),
                ),
              ] else if (isEmergencyStep) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _numACtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(labelText: 'Nombre secret 1'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _numBCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(labelText: 'Nombre secret 2'),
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
                    hintText: 'Ex: jour de naissance + mois',
                    prefixIcon: Icon(Icons.lightbulb_outline_rounded),
                  ),
                ),
                      ] else
                        PinDots(length: _pin.length, maxLength: _pinLength),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Text(_error!, style: const TextStyle(color: Colors.redAccent)).animate().shake(),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              if (widget.isSetup && !state.deviceUnlockAvailable && _setupStep == _SetupStep.pin)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.glassCard().copyWith(
                    color: Colors.orange.withValues(alpha: 0.12),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.35)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: Colors.orangeAccent, size: 28),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verrouillage du téléphone indisponible',
                              style: TextStyle(fontWeight: FontWeight.w700, color: Colors.orangeAccent),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Aucun schéma, code PIN ou empreinte n\'est configuré sur cet appareil. '
                              'Continuez avec votre code CredHub à 6 chiffres — c\'est votre seule méthode de déverrouillage.',
                              style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (widget.isSetup && state.deviceUnlockAvailable && _setupStep == _SetupStep.pin)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.glassCard(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.phonelink_lock_rounded,
                            color: _deviceUnlockActivated ? Colors.greenAccent : AppTheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Déverrouillage du téléphone',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Schéma, PIN, empreinte ou Face ID — selon votre appareil (${state.deviceUnlockModeLabel})',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (_deviceUnlockActivated)
                            const Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: _activatingDeviceUnlock || _deviceUnlockActivated
                            ? null
                            : () => _activateDeviceUnlock(state),
                        child: _activatingDeviceUnlock
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                _deviceUnlockActivated
                                    ? 'Activé et validé'
                                    : 'Activer et valider',
                              ),
                      ),
                    ],
                  ),
                ),
              if (isRecoveryStep)
                FilledButton(
                  onPressed: () => _completeSetup(state),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Continuer'),
                )
              else if (isEmergencyStep)
                FilledButton(
                  onPressed: () => _finalizeSetup(state),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Créer mon coffre'),
                )
              else
                PinPad(
                  showDeviceUnlock: !widget.isSetup && state.deviceUnlockEnabled,
                  onDigit: _onDigit,
                  onBackspace: () {
                    if (_pin.isNotEmpty) {
                      setState(() => _pin = _pin.substring(0, _pin.length - 1));
                    }
                  },
                  onDeviceUnlock: () async {
                    final appState = context.read<AppState>();
                    if (!appState.canQuickUnlockWithDevice) {
                      setState(() => _error =
                          'Entrez d\'abord votre code CredHub (première ouverture)');
                      return;
                    }
                    final ok = await appState.unlockWithDeviceLock();
                    if (!ok && mounted) {
                      setState(() => _error =
                          'Échec — utilisez ${appState.deviceUnlockModeLabel} ou votre code');
                    }
                  },
                ),
              if (widget.isSetup && _setupStep != _SetupStep.pin)
                TextButton(onPressed: _resetSetup, child: const Text('Recommencer')),
              if (!widget.isSetup)
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const RecoveryScreen()),
                            );
                          },
                          child: const Text('Code oublié ? Récupérer avec la phrase secrète'),
                        ),
                        if (state.hasEmergencyBackup)
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const EmergencyRecoveryScreen()),
                              );
                            },
                            child: const Text('PIN et phrase oubliés ? Défi mathématique (2e facteur)'),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
