import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/app_colors.dart';
import '../core/constants.dart';
import '../widgets/floating_nav_bar.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/dashboard/providers/dashboard_provider.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/dashboard/screens/live_feed_screen.dart';
import '../services/audio_player_service.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              DashboardScreen(
                onTabChange: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
              ),
              const LiveFeedScreen(),
              _HistoryTab(),
              _SettingsTab(),
            ],
          ),
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: FloatingNavBar(
              currentIndex: _currentIndex,
              onTap: (i) => setState(() => _currentIndex = i),
            ),
          ),
        ],
      ),
    );
  }
}

// ── History Tab ────────────────────────────────────────────────────────────────

class _HistoryTab extends StatefulWidget {
  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  final List<String> _filters = ['All Cries', 'Hunger', 'Sleepy', 'Discomfort', 'Pain'];
  String _filter = 'All Cries';
  DateTime? _selectedDate;

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> all) {
    // Be permissive: treat any entry with some cry information as history.
    final realAnalyses = all.where((e) {
      final cryRaw = (e['cry_type'] ?? e['cryType'] ?? e['last_cry_type'])?.toString();
      if (cryRaw == null || cryRaw.isEmpty || cryRaw == 'Initial') return false;
      return true;
    }).toList();

    var filtered = realAnalyses;

    if (_filter != 'All Cries') {
      final filterLower = _filter.toLowerCase();
      filtered = filtered.where((e) {
        final t = (e['cry_type'] ?? e['cryType'] ?? e['last_cry_type'])?.toString().toLowerCase() ?? '';
        if (filterLower == 'sleepy') return t.contains('sleep');
        return t.contains(filterLower);
      }).toList();
    }
    
    // Filter by date if selected
    if (_selectedDate != null) {
      filtered = filtered.where((e) {
        final rawDate = (e['saved_at'] ?? e['created_at'] ?? e['timestamp'] ?? e['date'])?.toString();
        if (rawDate == null || rawDate.isEmpty) return false;
        final dt = DateTime.tryParse(rawDate);
        if (dt == null) return false;
        return dt.year == _selectedDate!.year && 
               dt.month == _selectedDate!.month && 
               dt.day == _selectedDate!.day;
      }).toList();
    }
    
    return filtered;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.cyan,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<DashboardProvider>(
        builder: (_, provider, __) {
          final items = _filtered(provider.history);
          return CustomScrollView(
            slivers: [
              // Sticky header
              SliverAppBar(
                pinned: true,
                backgroundColor: AppColors.background.withValues(alpha: 0.92),
                elevation: 0,
                automaticallyImplyLeading: false,
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Analysis History',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    Row(
                      children: [
                        if (_selectedDate != null)
                          IconButton(
                            icon: const Icon(Icons.clear_rounded, color: AppColors.textSecondary, size: 20),
                            onPressed: () => setState(() => _selectedDate = null),
                            tooltip: 'Clear Date Filter',
                          ),
                        GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _selectedDate != null ? AppColors.cyan.withValues(alpha: 0.1) : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.calendar_month_rounded, 
                                color: _selectedDate != null ? AppColors.cyan : AppColors.cyan.withValues(alpha: 0.7), 
                                size: 22),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(52),
                  child: Container(
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.borderGlass)),
                    ),
                    child: SizedBox(
                      height: 48,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        itemCount: _filters.length,
                        itemBuilder: (_, i) {
                          final f = _filters[i];
                          final active = f == _filter;
                          return GestureDetector(
                            onTap: () => setState(() => _filter = f),
                            child: Container(
                              margin: const EdgeInsets.only(right: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 0),
                              decoration: BoxDecoration(
                                color: active ? AppColors.violet : AppColors.glassWhite,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                    color: active ? AppColors.violet : AppColors.borderGlass),
                              ),
                              alignment: Alignment.center,
                              child: Text(f,
                                  style: GoogleFonts.spaceGrotesk(
                                      fontSize: 13, fontWeight: FontWeight.w600,
                                      color: active ? Colors.white : AppColors.textSecondary)),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              if (items.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.history_rounded, color: AppColors.textMuted, size: 48),
                        const SizedBox(height: 16),
                        Text('No history yet',
                            style: GoogleFonts.spaceGrotesk(fontSize: 16, color: AppColors.textSecondary)),
                        const SizedBox(height: 8),
                        Text('Run your first analysis to see results here.',
                            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted),
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text('TODAY',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 11, fontWeight: FontWeight.w700,
                            letterSpacing: 2, color: AppColors.textSecondary)),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => _buildHistoryCard(items[i], ctx),
                      childCount: items.length,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item, BuildContext ctx) {
    final rawType = item['cry_type']?.toString() ?? item['last_cry_type']?.toString() ?? 'Unknown';
    final name    = item['name']?.toString() ?? 'Unknown';
    final rawConf = item['confidence'];
    final conf    = rawConf is int
        ? rawConf
        : (rawConf is double ? rawConf.round() : int.tryParse('$rawConf') ?? 0);

    // ── Parse date ──────────────────────────────────────────────────────
    final rawDate = (item['saved_at'] ?? item['created_at'] ?? item['timestamp'] ?? item['date'])?.toString();
    String dateLabel = 'Recently';
    if (rawDate != null && rawDate.isNotEmpty) {
      final dt = DateTime.tryParse(rawDate);
      if (dt != null) {
        final now = DateTime.now();
        final diff = now.difference(dt);
        if (diff.inMinutes < 1) {
          dateLabel = 'Just now';
        } else if (diff.inMinutes < 60) {
          dateLabel = '${diff.inMinutes}m ago';
        } else if (diff.inHours < 24 && dt.day == now.day) {
          dateLabel = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} today';
        } else {
          dateLabel = '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        }
      }
    }

    Color typeColor; IconData typeIcon; String badgeText; String cardTitle;
    final tl = rawType.toLowerCase();

    if (tl.contains('hunger')) {
      typeColor = AppColors.cyan; typeIcon = Icons.restaurant_rounded;
      badgeText = 'HUNGER'; cardTitle = 'High Urgency Detected';
    } else if (tl.contains('sleep') || tl.contains('sleepy')) {
      typeColor = AppColors.violet; typeIcon = Icons.bedtime_rounded;
      badgeText = 'SLEEPY'; cardTitle = 'Fatigue Patterns Found';
    } else if (tl.contains('discomfort') || tl.contains('pain')) {
      typeColor = AppColors.warning; typeIcon = Icons.sentiment_dissatisfied_rounded;
      badgeText = 'DISCOMFORT'; cardTitle = 'Possible Discomfort';
    } else {
      typeColor = AppColors.cyan; typeIcon = Icons.medical_services_rounded;
      badgeText = rawType.toUpperCase(); cardTitle = 'Analysis Complete';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.glassWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGlass),
      ),
      child: Column(
        children: [
          // Top row: icon + title row + more_vert
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: typeColor.withValues(alpha: 0.2)),
                ),
                child: Icon(typeIcon, color: typeColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(badgeText,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 9, fontWeight: FontWeight.w700,
                              color: typeColor, letterSpacing: 1)),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(dateLabel,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(name.isNotEmpty ? '$cardTitle · $name' : cardTitle,
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                ]),
              ),
              const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary, size: 20),
            ],
          ),
          const SizedBox(height: 14),

          // Confidence bar
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Confidence Level', style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
            Text('$conf%', style: GoogleFonts.spaceGrotesk(
                fontSize: 11, fontWeight: FontWeight.w700, color: typeColor)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: conf / 100.0,
              minHeight: 6,
              backgroundColor: AppColors.borderGlass,
              valueColor: AlwaysStoppedAnimation<Color>(typeColor),
            ),
          ),
          const SizedBox(height: 14),

          // Action buttons
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.of(ctx).push(MaterialPageRoute(
                    builder: (_) => ProfileScreen(patient: item))),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.glassWhite,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderGlass),
                  ),
                  child: Center(child: Text('VIEW DETAILS',
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 10, fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary, letterSpacing: 1))),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: AudioPlayerService(),
              builder: (ctx, _) {
                final audio = item['audio_url'] ?? item['audio_path'] ?? item['audio'] ?? item['file_name'];
                final isThisPlaying = audio != null && AudioPlayerService().currentPlayingPath == audio.toString();

                return GestureDetector(
                  onTap: () {
                    if (audio != null && audio.toString().isNotEmpty) {
                      if (isThisPlaying) {
                        AudioPlayerService().stop();
                      } else {
                        AudioPlayerService().play(audio.toString());
                      }
                    } else {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('No audio recording available for this entry.'),
                          backgroundColor: AppColors.textSecondary,
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    decoration: BoxDecoration(
                      color: isThisPlaying ? AppColors.cyan.withValues(alpha: 0.1) : AppColors.violet.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isThisPlaying ? AppColors.cyan.withValues(alpha: 0.3) : AppColors.violet.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isThisPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                          color: isThisPlaying ? AppColors.cyan : AppColors.violet,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isThisPlaying ? 'STOP AUDIO' : 'PLAY AUDIO',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isThisPlaying ? AppColors.cyan : AppColors.violet,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ]),
        ],
      ),
    );
  }
}

// ── Settings / Profile Tab ─────────────────────────────────────────────────────

class _SettingsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Sticky header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.background,
                border: Border(bottom: BorderSide(color: AppColors.cyan.withValues(alpha: 0.1))),
              ),
              child: Row(
                children: [
                  const Icon(Icons.arrow_back_rounded, color: AppColors.cyan, size: 22),
                  Expanded(
                    child: Center(
                      child: Text('NEURAL PROFILE',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 16, fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary, letterSpacing: 2)),
                    ),
                  ),
                  const Icon(Icons.settings_rounded, color: AppColors.cyan, size: 22),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar section
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                // Outer glow
                                Container(
                                  width: 120, height: 120,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: AppColors.cyan.withValues(alpha: 0.25),
                                          blurRadius: 40, spreadRadius: 10)
                                    ],
                                  ),
                                ),
                                // Avatar circle
                                Container(
                                  width: 100, height: 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.surface,
                                    border: Border.all(color: AppColors.cyan, width: 2),
                                  ),
                                  child: const Icon(Icons.person_rounded, color: AppColors.cyan, size: 52),
                                ),
                                // Verified badge
                                Positioned(
                                  bottom: 2, right: 2,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppColors.cyan,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.background, width: 3),
                                    ),
                                    child: const Icon(Icons.verified_rounded,
                                        color: AppColors.background, size: 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text('Alex Johnson',
                                style: GoogleFonts.spaceGrotesk(
                                    fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                            const SizedBox(height: 4),
                            Text('PREMIUM AI MEMBER',
                                style: GoogleFonts.spaceGrotesk(
                                    fontSize: 11, fontWeight: FontWeight.w700,
                                    color: AppColors.cyan.withValues(alpha: 0.8), letterSpacing: 2)),
                          ],
                        ),
                      ),
                    ),

                    // GENERAL section
                    _sectionLabel('GENERAL'),
                    _settingsTile(
                      icon: Icons.manage_accounts_rounded,
                      title: 'Account Settings',
                      subtitle: 'Privacy, Security, and Linked Data',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Account Settings coming soon!')),
                        );
                      },
                    ),

                    const SizedBox(height: 20),

                    // SYSTEM DIAGNOSTICS section
                    _sectionLabel('SYSTEM DIAGNOSTICS'),
                    _settingsTile(
                      icon: Icons.memory_rounded,
                      title: 'AI Engine Info',
                      subtitle: 'Cry-Analysis Model v4.2.0-beta',
                    ),
                    const SizedBox(height: 8),
                    _settingsTile(
                      icon: Icons.info_rounded,
                      title: 'App Version',
                      subtitle: 'Build 1024.9 - Up to date',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text('STABLE',
                            style: GoogleFonts.spaceGrotesk(
                                fontSize: 9, fontWeight: FontWeight.w700,
                                color: AppColors.cyan, letterSpacing: 1)),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Terminate session
                    GestureDetector(
                      onTap: () async {
                        await context.read<AuthProvider>().logout();
                        if (context.mounted) {
                          Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
                            const SizedBox(width: 8),
                            Text('TERMINATE SESSION',
                                style: GoogleFonts.spaceGrotesk(
                                    fontSize: 13, fontWeight: FontWeight.w700,
                                    color: AppColors.danger, letterSpacing: 1)),
                          ],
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

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
    child: Text(text,
        style: GoogleFonts.spaceGrotesk(
            fontSize: 10, fontWeight: FontWeight.w700,
            color: AppColors.cyan.withValues(alpha: 0.7), letterSpacing: 2)),
  );

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: AppColors.glassCyan,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderCyan),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.cyan, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: GoogleFonts.inter(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ]),
            ),
            if (trailing != null)
              trailing
            else
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: AppColors.textSecondary, size: 14),
          ],
        ),
      ),
    );
  }
}
