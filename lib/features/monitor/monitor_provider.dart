import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../services/monitor_service.dart';
import '../../services/api_service.dart';

/// Callback signature: called each time a live segment is successfully analyzed.
typedef OnAnalysisResult = void Function(Map<String, dynamic> result);

class MonitorProvider with ChangeNotifier {
  final MonitorService _monitorService = MonitorService();
  final ApiService _api = ApiService();
  
  bool _isMonitoring = false;
  String _currentCryStatus = "Initializing Systems...";
  double _confidence = 0.0;
  String _riskLevel = "Low";
  String _recommendation = "";
  List<double> _audioSamples = List.generate(50, (_) => 0.0);
  String? _patientId;
  String? _patientName;
  OnAnalysisResult? _onAnalysisResult;
  
  final List<int> _segmentBytes = [];
  Timer? _analysisTimer;

  bool get isMonitoring => _isMonitoring;
  String get currentCryStatus => _currentCryStatus;
  double get confidence => _confidence;
  String get riskLevel => _riskLevel;
  String get recommendation => _recommendation;
  List<double> get audioSamples => _audioSamples;
  String? get patientId => _patientId;
  String? get patientName => _patientName;
  MonitorService get service => _monitorService;

  /// Start live monitoring.
  /// [patientId] — backend patient ID for attribution.
  /// [patientName] — display name for the HUD.
  /// [onAnalysisResult] — called after every successful analysis so results
  ///   can be pushed into DashboardProvider/history.
  Future<void> startMonitoring({
    String? patientId,
    String? patientName,
    OnAnalysisResult? onAnalysisResult,
  }) async {
    _patientId = patientId;
    _patientName = patientName;
    _onAnalysisResult = onAnalysisResult;
    _isMonitoring = true;
    _currentCryStatus = "Calibrating Sensors...";
    notifyListeners();

    await _monitorService.initializeCamera();
    
    // Start segment analysis timer (3.5s segments)
    _analysisTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) => _analyzeSegment());

    await _monitorService.startAudioStream((data) {
      if (!_isMonitoring) return;
      
      // Collect bytes for analysis
      _segmentBytes.addAll(data);

      // Update waveform visualization (real-time feedback)
      _audioSamples = data.take(50).map((b) => (b / 128.0) - 1.0).toList();
      if (_audioSamples.length < 50) {
        _audioSamples.addAll(List.generate(50 - _audioSamples.length, (_) => 0.0));
      }
      
      notifyListeners();
    });
  }

  Future<void> _analyzeSegment() async {
    if (_segmentBytes.isEmpty || !_isMonitoring) return;

    final bytes = Uint8List.fromList(List.from(_segmentBytes));
    _segmentBytes.clear();
    
    _currentCryStatus = "AI PROCESSING...";
    notifyListeners();

    try {
      final result = await _api.analyzeAudioSegment(
        audioBytes: bytes,
        patientId: _patientId,
      );
      
      _currentCryStatus = result['cry_type'] ?? "NORMAL";
      _confidence = (result['confidence'] as num? ?? 0.0) / 100.0;
      _riskLevel = result['risk_level'] ?? "Low";
      _recommendation = result['recommendation'] ?? "";
      
      // ── Push result into history ──────────────────────────────────────
      // Enrich the API response with local patient context before
      // forwarding it to DashboardProvider.addAnalysisResult().
      final enriched = Map<String, dynamic>.from(result);
      enriched['patient_id'] = _patientId;
      enriched['name'] = _patientName;
      enriched['source'] = 'live';
      enriched['saved_at'] = DateTime.now().toIso8601String();
      _onAnalysisResult?.call(enriched);
    } catch (e) {
      _currentCryStatus = "SIGNAL LOST";
    }
    notifyListeners();
  }

  Future<void> toggleCamera() async {
    await _monitorService.toggleCamera();
    notifyListeners();
  }

  Future<void> stopMonitoring() async {
    _isMonitoring = false;
    _currentCryStatus = "System Offline";
    _analysisTimer?.cancel();
    _segmentBytes.clear();
    _onAnalysisResult = null;
    await _monitorService.stopAll();
    notifyListeners();
  }
}
