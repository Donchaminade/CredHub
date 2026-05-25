import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';

/// Grille hexagonale + particules type « sécurité ».
class SecurityGridPainter extends CustomPainter {
  SecurityGridPainter({required this.pulse});

  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.06 + pulse * 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const spacing = 48.0;
    for (var x = -spacing; x < size.width + spacing; x += spacing) {
      for (var y = -spacing; y < size.height + spacing; y += spacing) {
        final offset = (y / spacing).floor().isEven ? spacing / 2 : 0.0;
        canvas.drawCircle(Offset(x + offset, y), 2.5, gridPaint);
      }
    }

    final lockPaint = Paint()
      ..color = AppTheme.accent.withValues(alpha: 0.08 + pulse * 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final centers = [
      Offset(size.width * 0.15, size.height * 0.22),
      Offset(size.width * 0.82, size.height * 0.18),
      Offset(size.width * 0.88, size.height * 0.72),
      Offset(size.width * 0.12, size.height * 0.78),
    ];

    for (final c in centers) {
      _drawShield(canvas, c, 28, lockPaint);
    }
  }

  void _drawShield(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r * 0.9)
      ..lineTo(center.dx + r * 0.75, center.dy - r * 0.35)
      ..lineTo(center.dx + r * 0.75, center.dy + r * 0.25)
      ..quadraticBezierTo(
        center.dx,
        center.dy + r * 0.95,
        center.dx - r * 0.75,
        center.dy + r * 0.25,
      )
      ..lineTo(center.dx - r * 0.75, center.dy - r * 0.35)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SecurityGridPainter oldDelegate) => oldDelegate.pulse != pulse;
}

/// Vagues animées en bas de l'écran.
class SecurityWavePainter extends CustomPainter {
  SecurityWavePainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    _drawWave(
      canvas,
      size,
      amplitude: 22,
      wavelength: size.width * 0.9,
      yBase: size.height * 0.88,
      color: AppTheme.primary.withValues(alpha: 0.22),
      phaseOffset: phase,
    );
    _drawWave(
      canvas,
      size,
      amplitude: 16,
      wavelength: size.width * 0.7,
      yBase: size.height * 0.92,
      color: AppTheme.accent.withValues(alpha: 0.16),
      phaseOffset: phase * 1.4 + 1.2,
    );
    _drawWave(
      canvas,
      size,
      amplitude: 10,
      wavelength: size.width * 0.55,
      yBase: size.height * 0.95,
      color: AppTheme.secondary.withValues(alpha: 0.12),
      phaseOffset: phase * 0.8 + 2.5,
      fill: true,
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required double amplitude,
    required double wavelength,
    required double yBase,
    required Color color,
    required double phaseOffset,
    bool fill = false,
  }) {
    final path = Path()..moveTo(0, size.height);
    const steps = 80;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = yBase +
          math.sin((x / wavelength) * math.pi * 2 + phaseOffset * math.pi * 2) * amplitude;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();

    final paint = Paint()
      ..color = color
      ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = fill ? 0 : 2;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SecurityWavePainter oldDelegate) => oldDelegate.phase != phase;
}

/// Ligne de scan type scanner sécurité.
class SecurityScanPainter extends CustomPainter {
  SecurityScanPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * progress;
    final gradient = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.accent.withValues(alpha: 0),
          AppTheme.accent.withValues(alpha: 0.35),
          AppTheme.accent.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, y - 30, size.width, 60));

    canvas.drawRect(Rect.fromLTWH(0, y - 2, size.width, 4), gradient);
  }

  @override
  bool shouldRepaint(SecurityScanPainter oldDelegate) => oldDelegate.progress != progress;
}
