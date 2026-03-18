import 'package:flutter/foundation.dart';
import '../../../services/api_service.dart';

class DashboardProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = false;
  bool _hasError = false;
  String? _errorMessage;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _history = [];
  // Local-only analyses created in this app session (not yet reflected by backend /history)
  final List<Map<String, dynamic>> _localAnalyses = [];
  List<Map<String, dynamic>> _patients = [];
  Map<String, int> _cryDistribution = {};
  Map<String, dynamic>? _activePatient;

  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic> get stats => _stats;
  List<Map<String, dynamic>> get history => _history;
  Map<String, int> get cryDistribution => _cryDistribution;
  Map<String, dynamic>? get activePatient => _activePatient;
  List<Map<String, dynamic>> get patients => _patients;

  void setActivePatient(Map<String, dynamic>? patient) {
    _activePatient = patient;
    notifyListeners();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _hasError = false;
      notifyListeners();
    }

    try {
      final data = await _api.getDashboard();
      final dist = await _api.getCryDistribution();
      final historyList = await _api.getHistory();
      final patientsList = await _api.getPatients();

      _stats = {
        'total_analyses': data['total_patients'] ?? 0,
        'today_analyses': data['scans_today'] ?? 0,
        'avg_confidence': data['avg_confidence'] ?? 0,
        'risk_alerts': data['risk_alerts'] ?? 0,
      };

      // Store patients and auto-select one if none is active
      _patients = patientsList;
      if (_activePatient == null && _patients.isNotEmpty) {
        // Pick the most recently created patient if possible
        _patients.sort((a, b) {
          final tA = a['created_at']?.toString() ?? '';
          final tB = b['created_at']?.toString() ?? '';
          return tB.compareTo(tA);
        });
        _activePatient = _patients.first;
      }

      // Merge backend history with any local analyses created in this session
      final Set<String> serverIds = historyList
          .map((e) => e['id']?.toString() ?? e['_id']?.toString() ?? '')
          .toSet();
      final mergedLocal = _localAnalyses.where((e) {
        final id = e['id']?.toString() ?? e['_id']?.toString() ?? '';
        return id.isEmpty || !serverIds.contains(id);
      }).toList();

      _history = [...mergedLocal, ...historyList];
      _cryDistribution = dist;
      _hasError = false;
    } catch (e) {
      _hasError = true;
      _errorMessage = 'Could not load dashboard data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addAnalysisResult(Map<String, dynamic> result) {
    // Normalize the shape so history & profile UIs can always render it
    final Map<String, dynamic> normalized = Map<String, dynamic>.from(result);

    // Ensure we always have a stable id
    normalized['id'] = normalized['id'] ??
        normalized['_id'] ??
        'local_${DateTime.now().millisecondsSinceEpoch}';

    // Normalize patient id & name
    normalized['patient_id'] = normalized['patient_id'] ??
        normalized['patientId'] ??
        normalized['patient'] ??
        _activePatient?['id']?.toString() ??
        _activePatient?['patient_id']?.toString();

    normalized['name'] = normalized['name'] ??
        normalized['patient_name'] ??
        _activePatient?['name'];

    // Normalize cry type
    normalized['cry_type'] = normalized['cry_type'] ??
        normalized['cryType'] ??
        normalized['type'] ??
        normalized['label'] ??
        'Analysis';

    // Normalize confidence percentage (0–100)
    if (!normalized.containsKey('confidence')) {
      final c = normalized['confidence_score'] ??
          normalized['score'] ??
          normalized['probability'];
      if (c is num) {
        normalized['confidence'] =
            c <= 1 ? (c * 100).round() : c.round();
      }
    }

    // Timestamp for ordering
    normalized['saved_at'] = normalized['saved_at'] ??
        normalized['created_at'] ??
        normalized['timestamp'] ??
        DateTime.now().toIso8601String();

    // Keep a local copy so these analyses are not lost when we refresh from backend
    _localAnalyses.insert(0, normalized);
    _history.insert(0, normalized);
    if (_history.length > 50) _history.removeLast();

    final type = normalized['cry_type']?.toString() ?? 'Normal';
    _cryDistribution[type] = (_cryDistribution[type] ?? 0) + 1;

    final stats = Map<String, dynamic>.from(_stats);
    stats['total_analyses'] = (stats['total_analyses'] as int? ?? 0) + 1;
    stats['today_analyses'] = (stats['today_analyses'] as int? ?? 0) + 1;
    _stats = stats;

    notifyListeners();
    _api.updateCryDistribution(_cryDistribution);
  }

  Future<bool> registerPatient(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _api.onboardPatient(data);
      if (result['success'] == true || result.containsKey('patient_id')) {
        // Mock data for immediate dashboard update if offline
        final Map<String, dynamic> patientData = Map<String, dynamic>.from(data);
        patientData['created_at'] = DateTime.now().toIso8601String();
        patientData['id'] = result['patient_id'] ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';
        patientData['confidence'] = 0;
        patientData['cry_type'] = 'Initial';
        
        _history.insert(0, patientData);
        _activePatient = patientData; // Set as active patient upon registration
        _hasError = false;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Registration failed.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
