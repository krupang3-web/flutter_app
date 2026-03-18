import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/app_colors.dart';
import '../../../core/constants.dart';

class ResultScreen extends StatefulWidget {
  final Map<String, dynamic> resultData;
  const ResultScreen({super.key, required this.resultData});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _confAnim;

  int get _conf {
    final raw = widget.resultData['confidence'];
    if (raw is int) return raw;
    if (raw is double) return raw.round();
    return int.tryParse('$raw') ?? 92;
  }

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _confAnim = Tween<double>(begin: 0, end: _conf / 100.0).animate(
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cryType = widget.resultData['cry_type']?.toString() ?? 'Analysis Complete';
    final name = widget.resultData['name']?.toString() ?? '';
    final suggestion = widget.resultData['suggestion']?.toString() ??
        'Check for physical discomfort, tight clothing, or diaper needs.';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Glow background
          Positioned(
            top: -100, left: MediaQuery.of(context).size.width / 2 - 150,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.1), blurRadius: 80, spreadRadius: 20)],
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
                          () => Navigator.pushNamedAndRemoveUntil(context, Constants.dashboardRoute, (_) => false)),
                      Text('Analysis Result',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 20, fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      _circleBtn(Icons.share_rounded, () {}),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    child: Column(
                      children: [
                        // ── Confidence Ring ─────────────────────────────────
                        const SizedBox(height: 16),
                        _buildConfidenceRing(),
                        const SizedBox(height: 28),

                        // ── Glassmorphic diagnosis card ─────────────────────
                        _buildDiagnosisCard(cryType, name),
                        const SizedBox(height: 20),

                        // ── Recommendations ──────────────────────────────────
                        _buildRecommendations(suggestion),
                        const SizedBox(height: 28),

                        // ── Action Buttons ─────────────────────────────────
                        _stitchButton(
                          label: 'Analyze Again',
                          icon: Icons.refresh_rounded,
                          filled: true,
                          onTap: () => Navigator.pushNamedAndRemoveUntil(
                              context, Constants.uploadRoute, (_) => false),
                        ),
                        const SizedBox(height: 12),
                        _stitchButton(
                          label: 'Save Result',
                          icon: Icons.bookmark_rounded,
                          filled: false,
                          onTap: () => Navigator.pushNamedAndRemoveUntil(
                              context, Constants.dashboardRoute, (_) => false),
                        ),
                      ],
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

  Widget _circleBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.borderGlass),
      ),
      child: Icon(icon, color: AppColors.textPrimary, size: 20),
    ),
  );

  // ── Confidence Ring ────────────────────────────────────────────────────────
  Widget _buildConfidenceRing() {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glow
          Container(
            width: 200, height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.cyan.withValues(alpha: 0.04),
              boxShadow: [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.1), blurRadius: 40, spreadRadius: 10)],
            ),
          ),
          // Background track
          const SizedBox(
            width: 192, height: 192,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 8,
              strokeCap: StrokeCap.round,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.surface),
            ),
          ),
          // Animated progress
          AnimatedBuilder(
            animation: _confAnim,
            builder: (_, __) => SizedBox(
              width: 192, height: 192,
              child: CircularProgressIndicator(
                value: _confAnim.value,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
              ),
            ),
          ),
          // Center text
          AnimatedBuilder(
            animation: _confAnim,
            builder: (_, __) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${(_confAnim.value * 100).toInt()}%',
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 48, fontWeight: FontWeight.w700, color: AppColors.cyan, height: 1)),
                Text('CONFIDENCE',
                    style: GoogleFonts.inter(
                        fontSize: 11, fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary, letterSpacing: 2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Diagnosis Card ─────────────────────────────────────────────────────────
  Widget _buildDiagnosisCard(String cryType, String name) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.glassCyan,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderCyan),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Stack(
            children: [
              // Top gradient line
              Positioned(
                top: 0, left: 0, right: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.transparent,
                      AppColors.cyan.withValues(alpha: 0.5),
                      Colors.transparent,
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: Column(
                  children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.cyan.withValues(alpha: 0.15),
                      ),
                      child: const Icon(Icons.medical_services_rounded, color: AppColors.cyan, size: 28),
                    ),
                    const SizedBox(height: 14),
                    Text(_formatCryType(cryType),
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text('Urgent attention recommended for your baby.',
                        style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                        textAlign: TextAlign.center),
                    if (name.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('Patient: $name',
                          style: GoogleFonts.inter(fontSize: 12, color: AppColors.cyan.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Recommendations ────────────────────────────────────────────────────────
  Widget _buildRecommendations(String suggestion) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('RECOMMENDATIONS',
            style: GoogleFonts.spaceGrotesk(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: AppColors.cyan.withValues(alpha: 0.8), letterSpacing: 2)),
        const SizedBox(height: 12),
        _recTile(suggestion),
        const SizedBox(height: 8),
        _recTile('Offer gentle physical contact or rocking to soothe distress.'),
      ],
    );
  }

  Widget _recTile(String text) => Container(
    padding: const EdgeInsets.all(14),
    margin: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.borderGlass),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle_rounded, color: AppColors.cyan, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text,
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
        ),
      ],
    ),
  );

  Widget _stitchButton({
    required String label,
    required IconData icon,
    required bool filled,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: filled ? AppColors.cyan : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: filled ? [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 4))] : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: filled ? AppColors.background : AppColors.textPrimary, size: 20),
          const SizedBox(width: 8),
          Text(label,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 15, fontWeight: FontWeight.w700,
                  color: filled ? AppColors.background : AppColors.textPrimary)),
        ],
      ),
    ),
  );

  String _formatCryType(String t) {
    if (!t.toLowerCase().contains('cry')) return '$t Cry Detected';
    return t;
  }
}
