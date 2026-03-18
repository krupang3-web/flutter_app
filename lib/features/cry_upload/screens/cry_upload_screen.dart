import 'dart:math';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/upload_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../../core/app_colors.dart';
import '../../../core/constants.dart';

class CryUploadScreen extends StatefulWidget {
  const CryUploadScreen({super.key});

  @override
  State<CryUploadScreen> createState() => _CryUploadScreenState();
}

class _CryUploadScreenState extends State<CryUploadScreen>
    with TickerProviderStateMixin {
  late AnimationController _ringCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _ringAnim;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _ringAnim = Tween<double>(begin: 0, end: 1).animate(_ringCtrl);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UploadProvider>().reset();
    });
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  /// Pick file and navigate to processing
  Future<void> _pickFile() async {
    final provider = context.read<DashboardProvider>();
    if (provider.activePatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please register or select a patient first.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['wav', 'mp3', 'aac', 'm4a', 'mp4', 'mov'],
      withData: true,
    );
    if (result == null || result.files.single.bytes == null) return;

    final file = result.files.single;
    if (!mounted) return;
    final upload = context.read<UploadProvider>();
    upload.setFile(file.bytes!, file.name);
    
    Navigator.pushNamed(context, Constants.processingRoute);
  }

  Future<void> _startLive() async {
    final provider = context.read<DashboardProvider>();
    if (provider.activePatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please register or select a patient first.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    final statuses = await [Permission.microphone].request();
    if (statuses[Permission.microphone] != PermissionStatus.granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Microphone permission required.'), backgroundColor: AppColors.danger),
      );
      return;
    }
    if (!mounted) return;
    Navigator.pushNamed(context, Constants.liveCaptureRoute);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final circleSize = size.width * 0.78;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background blobs
          Positioned(
            top: -80, left: -60,
            child: Container(
              width: 280, height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            bottom: -40, right: -40,
            child: Container(
              width: 220, height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.03),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _circleBtn(Icons.arrow_back_rounded,
                          onTap: () => Navigator.pop(context)),
                      Text('Cry Analysis',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 20, fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary, letterSpacing: -0.5)),
                      _circleBtn(Icons.help_outline_rounded, onTap: () {}),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Hero text
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Text('Listen & Understand',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 28, fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary, letterSpacing: -1)),
                      const SizedBox(height: 8),
                      Text("Upload your baby's cry and our AI will help you identify their needs.",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                              fontSize: 14, color: AppColors.textSecondary, height: 1.5)),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Circular upload zone
                Expanded(
                  child: Center(
                    child: GestureDetector(
                      onTap: _pickFile,
                      child: SizedBox(
                        width: circleSize, height: circleSize,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Glow behind circle
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.cyan.withValues(alpha: 0.12),
                                    blurRadius: 60, spreadRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                            // Rotating SVG-style ring
                            AnimatedBuilder(
                              animation: _ringAnim,
                              builder: (_, __) => CustomPaint(
                                size: Size(circleSize, circleSize),
                                painter: _RingPainter(_ringAnim.value),
                              ),
                            ),
                            // Glass circle fill
                            Container(
                              width: circleSize - 16, height: circleSize - 16,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.glassCyan,
                                border: Border.all(
                                    color: AppColors.cyan.withValues(alpha: 0.3), width: 1.5,
                                    style: BorderStyle.solid),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Animated pulse icon
                                  AnimatedBuilder(
                                    animation: _pulseCtrl,
                                    builder: (_, child) => Transform.scale(
                                      scale: 1.0 + _pulseCtrl.value * 0.08,
                                      child: child,
                                    ),
                                    child: const Icon(Icons.cloud_upload_rounded,
                                        color: AppColors.cyan, size: 52),
                                  ),
                                  const SizedBox(height: 12),
                                  Text('Tap to upload or drag audio',
                                      style: GoogleFonts.spaceGrotesk(
                                          fontSize: 14, fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary)),
                                  const SizedBox(height: 6),
                                  Text('WAV · MP3 · AAC',
                                      style: GoogleFonts.inter(
                                          fontSize: 10, fontWeight: FontWeight.w700,
                                          color: AppColors.cyan.withValues(alpha: 0.6),
                                          letterSpacing: 2)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Waveform visualization
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      _buildWaveform(),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.sync_rounded, color: AppColors.cyan, size: 16),
                          const SizedBox(width: 6),
                          Text('AI processing started...',
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 12, fontWeight: FontWeight.w700,
                                  color: AppColors.cyan, letterSpacing: 1)),
                        ],
                      ),
                    ],
                  ),
                ),

                // Live monitor button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: GestureDetector(
                    onTap: _startLive,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                        borderRadius: BorderRadius.circular(14),
                        color: AppColors.glassCyan,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.mic_rounded, color: AppColors.cyan, size: 20),
                          const SizedBox(width: 8),
                          Text('START LIVE AI MONITOR',
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 13, fontWeight: FontWeight.w700,
                                  color: AppColors.cyan, letterSpacing: 1)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, {required VoidCallback onTap}) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.2)),
      ),
      child: Icon(icon, color: AppColors.cyan, size: 20),
    ),
  );

  Widget _buildWaveform() {
    final heights = [16.0, 32.0, 24.0, 40.0, 16.0, 48.0, 32.0, 20.0, 40.0, 24.0, 12.0, 36.0, 44.0, 24.0, 32.0, 16.0];
    return SizedBox(
      height: 48,
      child: AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (_, __) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: heights.asMap().entries.map((e) {
            final scale = 0.6 + 0.4 * sin(_pulseCtrl.value * pi + e.key * 0.4);
            return Container(
              width: 4, height: e.value * scale,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: const LinearGradient(
                  colors: [AppColors.cyan, AppColors.cyanDim],
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Custom painter for the dashed/progress ring around the upload zone
class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Track ring
    final trackPaint = Paint()
      ..color = AppColors.cyan.withValues(alpha: 0.1)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    // Progress arc
    final progressPaint = Paint()
      ..shader = const LinearGradient(colors: [AppColors.cyan, AppColors.cyanDim])
          .createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2 + progress * 2 * pi,
      pi * 1.4 * (1 - progress * 0.3),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
