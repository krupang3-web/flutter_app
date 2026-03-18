import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/app_colors.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../../services/api_service.dart';
import '../../../services/audio_player_service.dart';

class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic> patient;

  const ProfileScreen({super.key, required this.patient});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _api = ApiService();
  Map<String, dynamic>? _detailedPatient;
  List<Map<String, dynamic>> _analyses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final p = widget.patient;
      // Prioritize patient_id (from analysis results) over id (which might be the analysis ID)
      final pid = p['patient_id']?.toString() ?? p['id']?.toString() ?? p['_id']?.toString() ?? '';
      
      if (pid.isEmpty) {
        setState(() {
          _detailedPatient = p;
          _isLoading = false;
        });
        return;
      }

      // Fetch patient details and detailed analyses list concurrently
      final results = await Future.wait([
        _api.getPatientById(pid),
        _api.getPatientAnalyses(pid),
      ]);

      if (mounted) {
        setState(() {
          _detailedPatient = results[0] as Map<String, dynamic>?;
          _analyses = results[1] as List<Map<String, dynamic>>? ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _detailedPatient = widget.patient;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Current base info
    final p = _detailedPatient ?? widget.patient;
    
    final name   = p['name']?.toString() ?? 'Patient';
    final age    = p['age_weeks']?.toString() ?? p['age']?.toString() ?? '—';
    final weight = p['weight']?.toString() ?? '—';
    final gender = p['gender']?.toString() ?? '—';
    final parent = p['parent_name']?.toString() ?? p['guardian']?.toString() ?? '—';
    
    // Normalize IDs for filtering
    final pid = p['id']?.toString() ?? p['patient_id']?.toString() ?? p['_id']?.toString() ?? '';
    final nameNorm = name.toLowerCase().trim();

    // ── Logic: Final Merge ──
    // 1. Start with the detailed analyses fetched from the API
    final List<Map<String, dynamic>> finalAnalyses = List.from(_analyses);
    final Set<String> seenIds = finalAnalyses.map((a) => a['id']?.toString() ?? a['_id']?.toString() ?? '').toSet();

    // 2. Supplement with DashboardProvider status (for very recent local-only scans)
    final providerHistory = context.read<DashboardProvider>().history;
    for (var item in providerHistory) {
      final cry = (item['cry_type'] ?? item['cryType'])?.toString();
      final hasConfidence = item.containsKey('confidence') || item.containsKey('conf');
      final isInitial = cry == 'Initial';
      final isPatientSummary = item.containsKey('last_cry_type') && !hasConfidence;

      if (cry != null && !isInitial && !isPatientSummary) {
        final eid = item['patient_id']?.toString() ?? item['patientId']?.toString() ?? item['id']?.toString() ?? item['_id']?.toString() ?? '';
        final ename = (item['name'] ?? item['patient_name'])?.toString().toLowerCase().trim() ?? '';
        
        bool match = (pid.isNotEmpty && eid == pid) || (nameNorm.isNotEmpty && ename == nameNorm);
        if (match) {
          final aid = item['id']?.toString() ?? item['_id']?.toString() ?? '';
          if (aid.isEmpty || !seenIds.contains(aid)) {
             finalAnalyses.add(item);
             if (aid.isNotEmpty) seenIds.add(aid);
          }
        }
      }
    }

    // Sort: Recent first
    finalAnalyses.sort((a, b) {
      final tA = (a['saved_at'] ?? a['created_at'] ?? a['timestamp'] ?? a['date'])?.toString() ?? '';
      final tB = (b['saved_at'] ?? b['created_at'] ?? b['timestamp'] ?? b['date'])?.toString() ?? '';
      return tB.compareTo(tA);
    });

    final totalScans = finalAnalyses.length;
    final double avgConf = totalScans == 0
        ? 0
        : (finalAnalyses
                .map((a) {
                  final c = a['confidence'];
                  if (c is num) return c.toDouble();
                  return double.tryParse('$c') ?? 0.0;
                })
                .reduce((a, b) => a + b) /
            totalScans);

    final riskAlerts = finalAnalyses.where((a) {
      final r = (a['risk_level'] ?? a['last_risk_level'])?.toString().toLowerCase() ?? '';
      return r == 'high';
    }).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -80, left: -80,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.cyan.withValues(alpha: 0.06)),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _circleBackBtn(context),
                      Text('PATIENT PROFILE',
                          style: GoogleFonts.spaceGrotesk(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: 2)),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                Expanded(
                  child: _isLoading 
                    ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
                    : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroCard(name, parent, age, weight, gender),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(child: _statBox('SCANS', '$totalScans', AppColors.cyan)),
                            const SizedBox(width: 12),
                            Expanded(child: _statBox('AVG CONF', '${avgConf.round()}%', AppColors.violet)),
                            const SizedBox(width: 12),
                            Expanded(child: _statBox('RISK ALERTS', '$riskAlerts', AppColors.danger)),
                          ],
                        ),
                        const SizedBox(height: 32),
                        _sectionLabel('ANALYSIS HISTORY'),
                        const SizedBox(height: 16),
                        if (finalAnalyses.isEmpty)
                          _emptyState()
                        else
                          ...finalAnalyses.map((a) => _analysisTile(a)),
                        const SizedBox(height: 32),
                        _sectionLabel('CRY DISTRIBUTION'),
                        const SizedBox(height: 16),
                        _buildDistribution(finalAnalyses),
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

  Widget _circleBackBtn(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pop(context),
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.surface, border: Border.all(color: AppColors.borderGlass)),
      child: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: 20),
    ),
  );

  Widget _buildHeroCard(String name, String parent, String age, String weight, String gender) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.cyan, AppColors.violet], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.2)),
            child: Center(
              child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'P',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.spaceGrotesk(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                if (parent != '—')
                  Text('Guardian: $parent', style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _chip('$age w', 'AGE'),
                    _chip('$weight kg', 'WT'),
                    _chip(gender, 'SEX'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String val, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
    child: Column(
      children: [
        Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 1)),
      ],
    ),
  );

  Widget _statBox(String label, String value, Color color) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.glassCyan, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderCyan)),
    child: Column(
      children: [
        Text(value, style: GoogleFonts.spaceGrotesk(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1)),
      ],
    ),
  );

  Widget _sectionLabel(String t) => Text(t, style: GoogleFonts.spaceGrotesk(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.cyan, letterSpacing: 2));

  Widget _emptyState() => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(color: AppColors.glassWhite, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderGlass)),
    child: Center(
      child: Column(
        children: [
          const Icon(Icons.history_rounded, color: AppColors.textMuted, size: 36),
          const SizedBox(height: 12),
          Text('No analyses recorded yet', style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text('Run an analysis to see results here.', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted), textAlign: TextAlign.center),
        ],
      ),
    ),
  );

  Widget _analysisTile(Map<String, dynamic> a) {
    final cryType = (a['cry_type'] ?? a['last_cry_type'] ?? a['cryType'])?.toString() ?? 'Analysis';
    final rawConf = a['confidence'];
    final conf = rawConf is num ? rawConf.round() : int.tryParse('$rawConf') ?? 0;
    final savedAt = (a['saved_at'] ?? a['created_at'] ?? a['timestamp'] ?? a['date'])?.toString() ?? '';
    DateTime? dt = DateTime.tryParse(savedAt);

    Color color; IconData icon;
    final tl = cryType.toLowerCase();
    if (tl.contains('hunger')) { color = AppColors.cyan; icon = Icons.restaurant_rounded; }
    else if (tl.contains('sleep')) { color = AppColors.violet; icon = Icons.bedtime_rounded; }
    else if (tl.contains('pain') || tl.contains('discomfort')) { color = AppColors.danger; icon = Icons.sentiment_dissatisfied_rounded; }
    else { color = AppColors.cyan; icon = Icons.medical_services_rounded; }

    final audio = a['audio_url'] ?? a['audio_path'] ?? a['audio'] ?? a['file_name'];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.glassWhite, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderGlass)),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cryType, style: GoogleFonts.spaceGrotesk(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(dt != null ? '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}' : 'Recently',
                    style: GoogleFonts.inter(fontSize: 10, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (audio != null)
            AnimatedBuilder(
              animation: AudioPlayerService(),
              builder: (ctx, _) {
                final isPlaying = AudioPlayerService().currentPlayingPath == audio.toString();
                return IconButton(
                  icon: Icon(
                    isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                    color: AppColors.cyan,
                    size: 28,
                  ),
                  onPressed: () {
                    if (isPlaying) {
                      AudioPlayerService().stop();
                    } else {
                      AudioPlayerService().play(audio.toString());
                    }
                  },
                );
              },
            ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$conf%', style: GoogleFonts.spaceGrotesk(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
              Text('CONF', style: GoogleFonts.inter(fontSize: 8, color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDistribution(List<Map<String, dynamic>> analyses) {
    if (analyses.isEmpty) return const SizedBox.shrink();
    final Map<String, int> counts = {};
    for (var a in analyses) {
      final t = (a['cry_type'] ?? a['last_cry_type'] ?? a['cryType'])?.toString() ?? 'Other';
      counts[t] = (counts[t] ?? 0) + 1;
    }
    return Column(
      children: counts.entries.map((e) {
        final percent = (e.value / analyses.length);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  Text('${(percent * 100).round()}% (${e.value})', style: GoogleFonts.spaceGrotesk(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.cyan)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: LinearProgressIndicator(value: percent, minHeight: 6, backgroundColor: AppColors.surface, valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
