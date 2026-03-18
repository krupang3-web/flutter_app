import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/upload_provider.dart';
import '../../../core/app_colors.dart';
import '../../../core/constants.dart';
import '../../../features/dashboard/providers/dashboard_provider.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with TickerProviderStateMixin {
  late AnimationController _rotateCtrl;
  late AnimationController _progressCtrl;
  late AnimationController _scanCtrl;
  late AnimationController _pingCtrl;
  late Animation<double> _progressAnim;

  int _stepIndex = 0;
  final List<Map<String, dynamic>> _steps = [
    {'label': 'Acoustic signature captured', 'done': false},
    {'label': 'Extracting feature layers...', 'done': false},
    {'label': 'Cross-referencing database', 'done': false},
    {'label': 'Neural processing...', 'done': false},
  ];

  bool _started = false;

  @override
  void initState() {
    super.initState();
    _rotateCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 6))..repeat();
    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))..repeat();
    _pingCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _progressCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12));
    _progressAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _progressCtrl, curve: Curves.easeInOut));

    WidgetsBinding.instance.addPostFrameCallback((_) => _startAnalysis());
  }

  @override
  void dispose() {
    _rotateCtrl.dispose(); _progressCtrl.dispose();
    _scanCtrl.dispose(); _pingCtrl.dispose();
    super.dispose();
  }

  Future<void> _startAnalysis() async {
    if (_started) return;
    _started = true;
    _progressCtrl.forward();

    final uploadProvider = context.read<UploadProvider>();
    final dashProvider = context.read<DashboardProvider>();

    // Advance step labels
    for (int i = 0; i < _steps.length; i++) {
      await Future.delayed(Duration(milliseconds: 1800 + i * 1400));
      if (!mounted) return;
      setState(() {
        if (i > 0) _steps[i - 1]['done'] = true;
        _stepIndex = i;
      });
    }

    try {
      final result = await uploadProvider.analyze();
      if (!mounted) return;

      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Analysis failed. Please try again.'), backgroundColor: AppColors.danger),
        );
        Navigator.pop(context);
        return;
      }

      // Inject patient name/id into result for history
      final Map<String, dynamic> enriched = Map<String, dynamic>.from(result);
      final patient = dashProvider.activePatient;
      if (patient != null) {
        enriched.putIfAbsent('patient_id', () => patient['id']?.toString() ?? patient['patient_id']?.toString() ?? '');
        enriched.putIfAbsent('name', () => patient['name']?.toString() ?? '');
      }
      enriched['saved_at'] = DateTime.now().toIso8601String();

      // Save to history
      dashProvider.addAnalysisResult(enriched);

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, Constants.resultRoute,
          arguments: enriched);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Analysis failed: $e'), backgroundColor: AppColors.danger),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Top-left glow
          Positioned(top: -60, left: -60,
            child: Container(width: 300, height: 300,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.08)))),
          // Bottom-right glow
          Positioned(bottom: -60, right: -60,
            child: Container(width: 260, height: 260,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.05)))),

          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text('Cry Analysis',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.spaceGrotesk(
                                fontSize: 18, fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.of(context).size.height - 180, // Approximate height minus headers and footers
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildRings(),
                          const SizedBox(height: 32),

                          // Status text
                          Text('AI Analyzing Cry Pattern...',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 26, fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary, letterSpacing: -0.5)),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              'Our neural network is identifying the acoustic signatures of infant distress. Please ensure background noise is minimal.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Progress module
                          _buildProgressModule(),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: AnimatedBuilder(
                    animation: _pingCtrl,
                    builder: (_, __) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.cyan.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.1)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.cyan.withValues(alpha: 0.5 + 0.5 * _pingCtrl.value),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('REAL-TIME ANALYSIS ACTIVE',
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 10, fontWeight: FontWeight.w700,
                                  color: AppColors.cyan, letterSpacing: 1.5)),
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

  // ── Nested Rings ─────────────────────────────────────────────────────────
  Widget _buildRings() {
    return AnimatedBuilder(
      animation: Listenable.merge([_rotateCtrl, _scanCtrl]),
      builder: (_, __) => SizedBox(
        width: 260, height: 260,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Orbiting outer ring with node
            Transform.rotate(
              angle: _rotateCtrl.value * 2 * pi,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer decorative ring
                  Container(
                    width: 260, height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cyan.withValues(alpha: 0.1)),
                    ),
                  ),
                  // Orbiting node at top
                  Positioned(
                    top: 0,
                    child: Container(
                      width: 12, height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.cyan,
                        boxShadow: [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.8), blurRadius: 10)],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Middle ring with neon glow
            Container(
              width: 208, height: 208,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4), width: 4),
                boxShadow: [
                  BoxShadow(color: AppColors.cyan.withValues(alpha: 0.2), blurRadius: 20),
                  BoxShadow(color: AppColors.cyan.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 0, offset: Offset.zero),
                ],
              ),
            ),

            // Inner circle with icon + scanning line
            Container(
              width: 158, height: 158,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.08),
              ),
              child: ClipOval(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.graphic_eq_rounded, color: AppColors.cyan, size: 64),
                    // Scanning line
                    Positioned(
                      top: 79.0 + (sin(_scanCtrl.value * pi * 2) * 50.0),
                      left: 4, right: 4,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.transparent,
                            AppColors.cyan.withValues(alpha: 0.7),
                            Colors.transparent,
                          ]),
                          borderRadius: BorderRadius.circular(1),
                          boxShadow: [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.5), blurRadius: 6)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Progress Module ────────────────────────────────────────────────────────
  Widget _buildProgressModule() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.glassCyan,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.1)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Icon(Icons.psychology_rounded, color: AppColors.cyan, size: 16),
                  const SizedBox(width: 6),
                  Text('NEURAL PROCESSING',
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary, letterSpacing: 1)),
                ]),
                AnimatedBuilder(
                  animation: _progressAnim,
                  builder: (_, __) => Text('${(_progressAnim.value * 100).toInt()}%',
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.cyan)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedBuilder(
              animation: _progressAnim,
              builder: (_, __) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progressAnim.value,
                  minHeight: 8,
                  backgroundColor: AppColors.cyan.withValues(alpha: 0.1),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ..._steps.asMap().entries.map((e) {
              final i = e.key;
              final step = e.value;
              final isDone = step['done'] as bool;
              final isCurrent = i == _stepIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(
                      isDone ? Icons.check_circle_rounded : Icons.sync_rounded,
                      color: isDone ? AppColors.cyan.withValues(alpha: 0.6) : isCurrent ? AppColors.cyan : AppColors.textMuted,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(step['label'] as String,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDone
                                ? AppColors.textSecondary
                                : isCurrent ? AppColors.textPrimary : AppColors.textMuted,
                            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
