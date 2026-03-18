import 'dart:math';
import 'cry_insight_model.dart';

/// Tracks a single monitoring session with start/end time and aggregate stats.
class MonitoringSessionModel {
  final String sessionId;
  final DateTime startTime;
  DateTime? endTime;
  final List<CryInsightModel> _insights = [];

  MonitoringSessionModel({
    String? sessionId,
    DateTime? startTime,
    this.endTime,
  })  : sessionId = sessionId ?? _generateId(),
        startTime = startTime ?? DateTime.now();

  // ── Session lifecycle ─────────────────────────────────────────────────────

  bool get isActive => endTime == null;

  Duration get duration =>
      (endTime ?? DateTime.now()).difference(startTime);

  String get durationFormatted {
    final d = duration;
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void addInsight(CryInsightModel insight) => _insights.add(insight);

  List<CryInsightModel> get insights => List.unmodifiable(_insights);

  int get insightCount => _insights.length;

  // ── Aggregate stats ───────────────────────────────────────────────────────

  Map<String, double> get averageCryDistribution {
    if (_insights.isEmpty) {
      return {'hunger': 0, 'pain': 0, 'sleep': 0, 'discomfort': 0};
    }
    double h = 0, p = 0, s = 0, d = 0;
    for (final i in _insights) {
      h += i.hungerProb;
      p += i.painProb;
      s += i.sleepProb;
      d += i.discomfortProb;
    }
    final n = _insights.length.toDouble();
    return {
      'hunger': h / n,
      'pain': p / n,
      'sleep': s / n,
      'discomfort': d / n,
    };
  }

  String get dominantTrend {
    final avg = averageCryDistribution;
    final dominant = avg.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return dominant.key[0].toUpperCase() + dominant.key.substring(1);
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'session_id': sessionId,
        'start_time': startTime.toIso8601String(),
        'end_time': endTime?.toIso8601String(),
        'insight_count': insightCount,
        'average_distribution': averageCryDistribution,
      };

  void end() => endTime = DateTime.now();

  // ── ID generation ─────────────────────────────────────────────────────────

  static String _generateId() {
    final r = Random();
    final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final rand = List.generate(4, (_) => r.nextInt(36).toRadixString(36)).join();
    return 'ses_${ts}_$rand';
  }
}
