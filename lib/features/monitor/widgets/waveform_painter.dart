import 'package:flutter/material.dart';
import '../../../core/app_colors.dart';

class WaveformPainter extends CustomPainter {
  final List<double> samples;
  final Color color;

  WaveformPainter({required this.samples, this.color = AppColors.cyan});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final centerY = size.height / 2;
    final step = size.width / (samples.length - 1);

    final path = Path();
    for (var i = 0; i < samples.length; i++) {
      final x = i * step;
      final y = centerY + (samples[i] * size.height / 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Add a glow effect
    canvas.drawPath(
      path,
      paint..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
    );
    canvas.drawPath(path, paint..maskFilter = null);
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) => true;
}
