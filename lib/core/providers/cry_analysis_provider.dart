import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/cry_insight_model.dart';
import '../models/monitoring_session_model.dart';
import '../repositories/history_repository.dart';

/// Single global source of truth for all cry analysis state.
///
/// Every screen (Dashboard, Live Monitor, Upload Result, Analytics, History)
/// must consume this provider instead of maintaining local analysis variables.
class CryInsightProvider extends ChangeNotifier {
  final HistoryRepository _historyRepo = HistoryRepository();

  // ── Current insight state ─────────────────────────────────────────────────
  CryInsightModel _currentInsight = CryInsightModel.empty();
  CryInsightModel get currentInsight => _currentInsight;

  // ── Session state ─────────────────────────────────────────────────────────
  MonitoringSessionModel? _currentSession;
  MonitoringSessionModel? get currentSession => _currentSession;
  bool get monitoringActive => _currentSession?.isActive ?? false;
  String get currentSessionId => _currentSession?.sessionId ?? '';

  // ── Monitoring status ─────────────────────────────────────────────────────
  String _monitoringStatus = 'Idle';
  String get monitoringStatus => _monitoringStatus;

  // ── History cache ─────────────────────────────────────────────────────────
  List<CryInsightModel> _historyCache = [];
  List<CryInsightModel> get historyCache => _historyCache;

  // ── Throttle guard ────────────────────────────────────────────────────────
  DateTime? _lastHistorySaveTime;

  // ── Convenience getters ───────────────────────────────────────────────────

  int get hungerPercentage => _currentInsight.hungerPercent;
  int get painPercentage => _currentInsight.painPercent;
  int get sleepPercentage => _currentInsight.sleepPercent;
  int get discomfortPercentage => _currentInsight.discomfortPercent;
  double get latestConfidence => _currentInsight.confidence;
  String get latestCryType => _currentInsight.dominantLabel;
  String get latestAnalysisTimestamp =>
      _currentInsight.isEmpty ? '' : _currentInsight.timestamp.toIso8601String();

  HistoryRepository get historyRepository => _historyRepo;

  // ── Intelligent insight message ───────────────────────────────────────────

  String get insightMessage {
    if (_currentInsight.isEmpty) return 'Start monitoring to get AI insights.';

    final session = _currentSession;
    if (session != null && session.insightCount > 2) {
      final avg = session.averageCryDistribution;
      final dominant = avg.entries.reduce((a, b) => a.value >= b.value ? a : b);

      if (dominant.key == 'hunger' && dominant.value > 0.35) {
        return 'Baby showing increasing hunger tendency during current monitoring session.';
      } else if (dominant.key == 'pain' && dominant.value > 0.35) {
        return 'Elevated distress patterns detected. Consider checking on baby.';
      } else if (dominant.key == 'sleep' && dominant.value > 0.35) {
        return 'Baby appears drowsy. This might be a good time for rest.';
      } else if (dominant.key == 'discomfort' && dominant.value > 0.35) {
        return 'Discomfort signals detected. Check diaper, clothing, or temperature.';
      }
    }

    // Single-analysis messages
    if (_currentInsight.painProb > 0.5) {
      return 'High distress detected. Immediate attention recommended.';
    } else if (_currentInsight.hungerProb > 0.5) {
      return 'Hunger patterns identified. Baby may need feeding.';
    } else if (_currentInsight.sleepProb > 0.5) {
      return 'Sleep-related crying detected. Baby may be tired.';
    } else if (_currentInsight.discomfortProb > 0.5) {
      return 'Discomfort signals present. Check baby\'s environment.';
    }

    return 'AI analysis active. Monitoring baby\'s cry patterns.';
  }

  // ── Session lifecycle ─────────────────────────────────────────────────────

  void startSession() {
    _currentSession = MonitoringSessionModel();
    _monitoringStatus = 'Live';
    notifyListeners();
  }

  void endSession() {
    _currentSession?.end();
    _monitoringStatus = 'Idle';
    notifyListeners();
  }

  // ── Core update method ────────────────────────────────────────────────────

  /// Updates global state from any analysis event (live or upload).
  ///
  /// 1. Updates in-memory state → triggers UI rebuild.
  /// 2. Persists to HistoryRepository (throttled to 5s).
  /// 3. Updates session aggregate data.
  Future<void> updateFromAnalysis(CryInsightModel insight) async {
    _currentInsight = insight;
    _monitoringStatus = monitoringActive ? 'Analyzing' : _monitoringStatus;
    notifyListeners();

    // Add to session
    _currentSession?.addInsight(insight);

    // Throttled history persistence (5-second window)
    final now = DateTime.now();
    if (_lastHistorySaveTime == null ||
        now.difference(_lastHistorySaveTime!).inSeconds >= 5) {
      _lastHistorySaveTime = now;
      await _historyRepo.saveEntry(insight);
      _historyCache = await _historyRepo.getAll();
    }
  }

  // ── Monitoring status ─────────────────────────────────────────────────────

  void setMonitoringStatus(String status) {
    if (_monitoringStatus != status) {
      _monitoringStatus = status;
      notifyListeners();
    }
  }

  // ── Legacy compatibility: parse flat result maps ──────────────────────────

  void parseAndSetFromResult(Map<String, dynamic> result) {
    final insight = CryInsightModel.fromApiResult(
      result,
      sessionId: currentSessionId,
      source: monitoringActive ? 'live' : 'upload',
    );
    updateFromAnalysis(insight);
  }

  /// Simple single-field update for backward compatibility.
  void updateAnalysis({
    int? hunger,
    int? pain,
    int? sleep,
    int? discomfort,
    String? cryType,
    double? confidence,
  }) {
    final insight = CryInsightModel(
      hungerProb: (hunger ?? hungerPercentage) / 100.0,
      painProb: (pain ?? painPercentage) / 100.0,
      sleepProb: (sleep ?? sleepPercentage) / 100.0,
      discomfortProb: (discomfort ?? discomfortPercentage) / 100.0,
      dominantLabel: cryType ?? latestCryType,
      confidence: confidence ?? latestConfidence,
      timestamp: DateTime.now(),
      sessionId: currentSessionId,
      source: monitoringActive ? 'live' : 'upload',
    );
    updateFromAnalysis(insight);
  }

  // ── Load persisted history on startup ─────────────────────────────────────

  Future<void> loadHistory() async {
    _historyCache = await _historyRepo.getAll();
    notifyListeners();
  }

  // ── Mock inference for demo/fallback ──────────────────────────────────────

  /// Generates a realistic random cry distribution to simulate variation
  /// when audio is invalid or model confidence is low.
  CryInsightModel generateMockInsight() {
    final r = Random();
    // Dirichlet-like: generate 4 random values then normalize
    final raw = List.generate(4, (_) => r.nextDouble() + 0.1);
    final sum = raw.reduce((a, b) => a + b);
    final probs = raw.map((v) => v / sum).toList();

    final labels = ['Hunger', 'Pain', 'Sleep', 'Discomfort'];
    int maxIdx = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[maxIdx]) maxIdx = i;
    }

    return CryInsightModel(
      hungerProb: probs[0],
      painProb: probs[1],
      sleepProb: probs[2],
      discomfortProb: probs[3],
      dominantLabel: labels[maxIdx],
      confidence: probs[maxIdx],
      timestamp: DateTime.now(),
      sessionId: currentSessionId,
      source: 'live',
    );
  }
}
