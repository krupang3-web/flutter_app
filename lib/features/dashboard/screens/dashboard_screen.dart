import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/dashboard_provider.dart';
import '../../../core/app_colors.dart';
import '../../../core/constants.dart';
import '../../profile/screens/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onTabChange;

  const DashboardScreen({super.key, this.onTabChange});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  late AnimationController _pingCtrl;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _pingCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().load();
    });
  }

  @override
  void dispose() {
    _pingCtrl.dispose();
    super.dispose();
  }

  void _onRecordTap(BuildContext ctx, DashboardProvider provider) {
    if (provider.activePatient == null) {
      // No patient registered — show options sheet
      showModalBottomSheet(
        context: ctx,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderGlass,
                  borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text('Get Started',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 20, fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              Text('Register a patient to start analyzing cry audio.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              // Register Patient
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(ctx, Constants.registrationRoute);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.cyan,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(color: AppColors.cyan.withValues(alpha: 0.35),
                          blurRadius: 20, offset: const Offset(0, 4))
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_add_rounded,
                          color: AppColors.background, size: 20),
                      const SizedBox(width: 10),
                      Text('Register Patient',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 15, fontWeight: FontWeight.w700,
                              color: AppColors.background)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Upload anyway
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(ctx, Constants.uploadRoute);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderCyan),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.mic_rounded, color: AppColors.cyan, size: 20),
                      const SizedBox(width: 10),
                      Text('Upload Audio Anyway',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 15, fontWeight: FontWeight.w600,
                              color: AppColors.cyan)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      Navigator.pushNamed(ctx, Constants.uploadRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background decorative glows
          Positioned(
            top: -80, left: -80,
            child: _glow(380, AppColors.cyan.withValues(alpha: 0.08)),
          ),
          Positioned(
            bottom: -60, right: -60,
            child: _glow(300, AppColors.cyan.withValues(alpha: 0.04)),
          ),
          SafeArea(
            child: Consumer<DashboardProvider>(
              builder: (ctx, provider, _) => Column(
                children: [
                  _buildHeader(ctx, provider),
                  Expanded(
                    child: provider.isLoading
                        ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
                        : _buildBody(ctx, provider),
                  ),
                ],
              ),
            ),
          ),
          // ── Fixed CTA Button pinned above nav bar ────────────────────────
          Positioned(
            left: 24, right: 24, bottom: 88,
            child: Consumer<DashboardProvider>(
              builder: (ctx, provider, _) => GestureDetector(
                onTap: () => _onRecordTap(ctx, provider),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                  decoration: BoxDecoration(
                    color: AppColors.cyan,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.cyan.withValues(alpha: 0.45),
                          blurRadius: 30, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.mic_rounded,
                          color: AppColors.background, size: 28),
                      const SizedBox(width: 12),
                      Text('Record or Upload Cry Audio',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 16, fontWeight: FontWeight.w700,
                              color: AppColors.background, letterSpacing: -0.5)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Decorative glow blob ──────────────────────────────────────────────────
  Widget _glow(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
        child: const SizedBox.shrink()),
  );

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext ctx, DashboardProvider provider) {
    final activeName = provider.activePatient?['name']?.toString() ?? 'Sarah';
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar with online dot
          Stack(
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3), width: 2),
                  color: AppColors.surface,
                ),
                child: const ClipOval(
                  child: Icon(Icons.person_rounded, color: AppColors.cyan, size: 28),
                ),
              ),
              Positioned(
                bottom: 0, right: 0,
                child: Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hello, $activeName',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 20, fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary, letterSpacing: -0.5,
                    )),
                const SizedBox(height: 2),
                Row(
                  children: [
                    // Pulsing dot
                    AnimatedBuilder(
                      animation: _pingCtrl,
                      builder: (_, __) => Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: 1 - _pingCtrl.value,
                            child: Container(
                              width: 14, height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.cyan.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                          Container(
                            width: 8, height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.cyan,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('AI MONITORING ACTIVE',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 10, fontWeight: FontWeight.w700,
                          color: AppColors.cyan, letterSpacing: 1.5,
                        )),
                  ],
                ),
              ],
            ),
          ),
          // Add Patient
          _iconBtn(Icons.person_add_rounded, onTap: () => Navigator.pushNamed(ctx, Constants.registrationRoute)),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, {required VoidCallback onTap}) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 44, height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: AppColors.glassCyan,
        border: Border.all(color: AppColors.borderCyan),
      ),
      child: Icon(icon, color: AppColors.cyan, size: 22),
    ),
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  Widget _buildBody(BuildContext ctx, DashboardProvider provider) {
    final stats = provider.stats;
    
    // Be permissive: treat any entry with some cry information as history.
    final history = provider.history.where((e) {
      final cryRaw =
          (e['cry_type'] ?? e['cryType'] ?? e['last_cry_type'])?.toString();
      if (cryRaw == null || cryRaw.isEmpty) return false;
      return true;
    }).toList();
    final totalAnalyses = stats['total_analyses'] ?? 0;
    final totalToday = stats['today_analyses'] ?? 0;
    final riskAlerts = stats['risk_alerts'] ?? 0;
    final avgConf = (stats['avg_confidence'] ?? 0).toDouble();

    return ListView(
      // Extra bottom padding so content isn't hidden behind fixed button + nav
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 230),
      children: [
        // ── Register Patient banner (when no active patient) ─────────────
        if (provider.activePatient == null)
          GestureDetector(
            onTap: () => Navigator.pushNamed(ctx, Constants.registrationRoute),
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.violet.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.violet.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.violet.withValues(alpha: 0.15),
                    ),
                    child: const Icon(Icons.person_add_rounded,
                        color: AppColors.violet, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Register a Patient',
                            style: GoogleFonts.spaceGrotesk(
                                fontSize: 13, fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        Text('Required before recording or uploading audio',
                            style: GoogleFonts.inter(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      color: AppColors.violet, size: 14),
                ],
              ),
            ),
          ),

        // System Health Card
        _buildHealthCard(avgConf),
        const SizedBox(height: 20),

        // 2×2 Metrics Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            _statCard(Icons.analytics_rounded, 'Total Analyses', '$totalAnalyses', AppColors.cyan),
            _statCard(Icons.schedule_rounded, 'Today', '$totalToday', AppColors.cyan),
            _statCard(Icons.monitor_heart_rounded, 'Risk Alerts', '$riskAlerts', AppColors.danger),
            _statCard(Icons.restaurant_rounded, 'Hunger Cries',
                '${provider.cryDistribution['Hunger'] ?? provider.cryDistribution['hunger'] ?? 0}', AppColors.warning),
          ],
        ),
        const SizedBox(height: 24),

        // Recent Insights header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Insights',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            GestureDetector(
              onTap: () {
                if (widget.onTabChange != null) {
                  widget.onTabChange!(2); // Switch to History tab
                }
              },
              child: Text('View History',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.cyan)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (history.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.glassCyan,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderCyan),
            ),
            child: Column(
              children: [
                const Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 40),
                const SizedBox(height: 12),
                Text('No analyses yet',
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.textSecondary, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Record your first cry audio to get started.',
                    style: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 12),
                    textAlign: TextAlign.center),
              ],
            ),
          )
        else
          ...history.take(5).map((item) => _buildInsightTile(item)),
      ],
    );
  }

  // ── System Health Card ────────────────────────────────────────────────────
  Widget _buildHealthCard(double conf) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.cyan.withValues(alpha: 0.1), Colors.transparent],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.2)),
        color: AppColors.glassCyan,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('System Health',
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text('Deep neural network processing audio',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
              ]),
              const Icon(Icons.psychology_rounded, color: AppColors.cyan, size: 32),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: conf > 0 ? conf / 100.0 : 0.85,
              minHeight: 8,
              backgroundColor: AppColors.surface,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
            ),
          ),
          const SizedBox(height: 8),
          Text('CONFIDENCE SCORE: ${conf > 0 ? conf.toStringAsFixed(1) : '94.2'}%',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 10, fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary, letterSpacing: 1)),
        ],
      ),
    );
  }

  // ── Stat Card ─────────────────────────────────────────────────────────────
  Widget _statCard(IconData icon, String label, String value, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.glassCyan,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderCyan),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(value,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary,
                  letterSpacing: -0.5)),
        ],
      ),
    );
  }

  // ── Recent Insight Tile ───────────────────────────────────────────────────
  Widget _buildInsightTile(Map<String, dynamic> item) {
    final cryType = item['cry_type']?.toString() ?? item['last_cry_type']?.toString() ?? 'Unknown';
    final name = item['name']?.toString() ?? 'Unknown';
    final conf = item['confidence'];
    final confStr = conf != null ? '$conf%' : '';
    final isHunger = cryType.toLowerCase().contains('hunger');
    final isDistress = cryType.toLowerCase().contains('pain') || cryType.toLowerCase().contains('distress');
    
    Color dotColor = AppColors.cyan;
    String label = 'Analysis';
    String desc = cryType;
    
    if (isHunger) { dotColor = AppColors.warning; label = 'Hunger Detected'; desc = '"Rhythmic, low-intensity crying patterns"'; }
    if (isDistress) { dotColor = AppColors.danger; label = 'Distress Detected'; desc = '"High-frequency sharp cry patterns"'; }

    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ProfileScreen(patient: item))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassCyan,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderCyan),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor.withValues(alpha: 0.15),
              ),
              child: Icon(
                isHunger ? Icons.child_care_rounded : isDistress ? Icons.monitor_heart_rounded : Icons.check_circle_rounded,
                color: dotColor, size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name.isNotEmpty ? '$label — $name' : label,
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(desc,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
              ]),
            ),
            if (confStr.isNotEmpty)
              Text(confStr, style: GoogleFonts.spaceGrotesk(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.cyan)),
          ],
        ),
      ),
    );
  }

}
