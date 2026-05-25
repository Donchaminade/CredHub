import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/widgets/splash/security_wave_painter.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _waveCtrl;
  late final AnimationController _scanCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _ringCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _scanCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))
      ..repeat();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _ringCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

    _timer = Timer(const Duration(milliseconds: 2800), widget.onFinished);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _waveCtrl.dispose();
    _scanCtrl.dispose();
    _pulseCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fond uni + grille sécurité
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: SecurityGridPainter(pulse: _pulseCtrl.value),
                size: Size.infinite,
              );
            },
          ),

          // Vagues animées
          AnimatedBuilder(
            animation: _waveCtrl,
            builder: (context, child) {
              return CustomPaint(
                painter: SecurityWavePainter(phase: _waveCtrl.value),
                size: Size.infinite,
              );
            },
          ),

          // Coins « secure »
          const Positioned(top: 48, left: 24, child: _SecureBadge(icon: Icons.shield_rounded, label: 'Chiffré')),
          const Positioned(
            top: 48,
            right: 24,
            child: _SecureBadge(icon: Icons.lock_outline_rounded, label: 'Local'),
          ),

          // Contenu central
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: Listenable.merge([_pulseCtrl, _ringCtrl, _scanCtrl]),
                  builder: (context, child) {
                    final pulse = 0.85 + _pulseCtrl.value * 0.15;
                    final ringAngle = _ringCtrl.value * math.pi * 2;

                    return SizedBox(
                      width: 160,
                      height: 160,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Anneau rotatif type périmètre sécurisé
                          Transform.rotate(
                            angle: ringAngle,
                            child: CustomPaint(
                              size: const Size(150, 150),
                              painter: _SecurityRingPainter(
                                color: AppTheme.primary.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                          // Halo pulse
                          Container(
                            width: 130 * pulse,
                            height: 130 * pulse,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.accent.withValues(alpha: 0.25 + _pulseCtrl.value * 0.2),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primary.withValues(alpha: 0.15 + _pulseCtrl.value * 0.1),
                                  blurRadius: 32,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                          ),
                          // Logo + scan
                          ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SvgPicture.asset(
                                  'assets/logo/credhub_icon.svg',
                                  width: 104,
                                  height: 104,
                                ),
                                CustomPaint(
                                  size: const Size(104, 104),
                                  painter: SecurityScanPainter(progress: _scanCtrl.value),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                )
                    .animate()
                    .scale(
                      begin: const Offset(0.75, 0.75),
                      curve: Curves.easeOutBack,
                      duration: 800.ms,
                    )
                    .fadeIn(),
                const SizedBox(height: 32),
                Text(
                  'CredHub',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.15, curve: Curves.easeOutCubic),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user_rounded, size: 16, color: AppTheme.accent.withValues(alpha: 0.9)),
                    const SizedBox(width: 6),
                    Text(
                      'Vos accès, centralisés et sécurisés',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                    ),
                  ],
                ).animate().fadeIn(delay: 450.ms),
                const SizedBox(height: 52),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppTheme.primary.withValues(alpha: 0.9),
                  ),
                ).animate().fadeIn(delay: 600.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SecureBadge extends StatelessWidget {
  const _SecureBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardDark.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: -0.3);
  }
}

class _SecurityRingPainter extends CustomPainter {
  _SecurityRingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const dashCount = 12;
    const sweep = math.pi * 2 / dashCount * 0.55;

    for (var i = 0; i < dashCount; i++) {
      final start = i * (math.pi * 2 / dashCount);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
