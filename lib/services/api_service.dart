import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import 'auth_service.dart';

class ApiService {
  final AuthService _authService = AuthService();
  static const String _localPatientsKey = 'local_patients_history';
  static const Duration _timeout = Duration(seconds: 12);

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<String?> _token() => _authService.getToken();

  Map<String, String> _headers(String? token) => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<http.Response> _getAuth(String path) async {
    final token = await _token();
    return http
        .get(
          Uri.parse('${Constants.apiBaseUrl}$path'),
          headers: _headers(token),
        )
        .timeout(_timeout);
  }

  Future<http.Response> _postAuth(String path, Map<String, dynamic> body) async {
    final token = await _token();
    return http
        .post(
          Uri.parse('${Constants.apiBaseUrl}$path'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
  }

  Future<http.Response> _putAuth(String path, Map<String, dynamic> body) async {
    final token = await _token();
    return http
        .put(
          Uri.parse('${Constants.apiBaseUrl}$path'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
  }

  Future<http.Response> _deleteAuth(String path) async {
    final token = await _token();
    return http
        .delete(
          Uri.parse('${Constants.apiBaseUrl}$path'),
          headers: _headers(token),
        )
        .timeout(_timeout);
  }

  // ── Local persistence helpers ─────────────────────────────────────────────

  Future<void> _saveLocalPatient(Map<String, dynamic> patient) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> localData = prefs.getStringList(_localPatientsKey) ?? [];
    final Map<String, dynamic> storedData = Map<String, dynamic>.from(patient);
    storedData['id'] ??= 'local_${DateTime.now().millisecondsSinceEpoch}';
    storedData['created_at'] = DateTime.now().toIso8601String();
    localData.insert(0, jsonEncode(storedData));
    if (localData.length > 50) localData.removeLast();
    await prefs.setStringList(_localPatientsKey, localData);
  }

  Future<List<Map<String, dynamic>>> _getLocalPatients() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> localData = prefs.getStringList(_localPatientsKey) ?? [];
    return localData
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .toList();
  }

  Future<void> _deleteLocalPatient(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> localData = prefs.getStringList(_localPatientsKey) ?? [];
    final updated = localData.where((e) {
      final decoded = jsonDecode(e) as Map<String, dynamic>;
      return decoded['id']?.toString() != id;
    }).toList();
    await prefs.setStringList(_localPatientsKey, updated);
  }

  // ── CORE: Upload audio file ───────────────────────────────────────────────
  Future<Map<String, dynamic>> analyzeAudioUpload({
    required Uint8List audioBytes,
    required String fileName,
    String? patientId,
  }) async {
    final token = await _token();
    final uri = Uri.parse('${Constants.apiBaseUrl}/analyze/upload');

    final request = http.MultipartRequest('POST', uri);
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (patientId != null) request.fields['patient_id'] = patientId;

    request.files.add(http.MultipartFile.fromBytes(
      'file',
      audioBytes,
      filename: fileName,
    ));

    final streamedResponse = await request.send().timeout(_timeout);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Audio analysis failed: ${response.statusCode}');
    }
  }

  // ── CORE: Analyze live audio segment ───────────────────────────────────────
  Future<Map<String, dynamic>> analyzeAudioSegment({
    required Uint8List audioBytes,
    String? patientId,
  }) async {
    final body = {
      if (patientId != null) 'patient_id': patientId,
      'audio_data': base64Encode(audioBytes),
    };
    final response = await _postAuth('/analyze/audio', body);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Segment analysis failed: ${response.statusCode}');
    }
  }

  // ── CORE: Register patient + save analysis ────────────────────────────────
  Future<Map<String, dynamic>> onboardPatient(Map<String, dynamic> data) async {
    try {
      await _saveLocalPatient(data);
      final response = await _postAuth('/patient/onboarding', data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        return {
          'success': true,
          ...decoded,
        };
      }
    } catch (_) {}
    return {'success': true, 'data': data, 'offline': true};
  }

  // ── Dashboard ─────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getDashboard() async {
    try {
      Map<String, dynamic> serverData = {};
      try {
        final response = await _getAuth('/dashboard');
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            serverData = decoded;
          } else if (decoded is Map && decoded.containsKey('data')) {
            serverData = decoded['data'] as Map<String, dynamic>;
          }
        }
      } catch (_) {}

      final localPatients = await _getLocalPatients();
      List<dynamic> recentPatients = (serverData['recent_patients'] as List?) ?? [];
      
      // Fallback: If no recent patients from server, try fetching all patients and using the most recent ones
      if (recentPatients.isEmpty) {
        try {
          final patientsList = await getPatients();
          // Sort by created_at descending if we can
          patientsList.sort((a, b) {
            final tA = a['created_at']?.toString() ?? '';
            final tB = b['created_at']?.toString() ?? '';
            return tB.compareTo(tA);
          });
          // take top 5
          recentPatients = patientsList.take(5).toList();
        } catch (_) {}
      }

      final Set<String> serverNames =
          recentPatients.map((p) => p['name']?.toString() ?? '').toSet();
      final filteredLocal =
          localPatients.where((p) => !serverNames.contains(p['name'])).toList();

      final allPatients = [...filteredLocal, ...recentPatients];
      final int totalScansToday = allPatients
          .where((p) {
            final created = p['created_at']?.toString() ?? '';
            if (created.isEmpty) return false;
            final date = DateTime.tryParse(created);
            if (date == null) return false;
            final now = DateTime.now();
            return date.day == now.day &&
                date.month == now.month &&
                date.year == now.year;
          })
          .length;

      // Compute avg confidence from recent history
      double totalConf = 0;
      int confCount = 0;
      for (final p in allPatients) {
        // Patients from server have confidence or avg_confidence in summary
        final c = p['confidence'] ?? p['avg_confidence'] ?? p['last_confidence'];
        if (c != null) {
          final v = c is num ? c.toDouble() : double.tryParse('$c');
          if (v != null && v > 0) {
            totalConf += v;
            confCount++;
          }
        }
      }
      final int avgConf = confCount > 0 ? (totalConf / confCount).round() : 0;

      final int riskAlerts = allPatients
          .where((p) =>
              p['risk_level']?.toString().toLowerCase() == 'high' ||
              p['last_risk_level']?.toString().toLowerCase() == 'high')
          .length;

      return {
        ...serverData,
        'recent_patients': allPatients,
        'total_patients': (serverData['total_patients'] ?? 0) + filteredLocal.length,
        'scans_today': totalScansToday,
        'avg_confidence': avgConf,
        'risk_alerts': riskAlerts,
      };
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  // ── Patients ──────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getPatients() async {
    try {
      final local = await _getLocalPatients();
      try {
        final response = await _getAuth('/patients');
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          List<dynamic> serverList = [];
          if (decoded is List) {
            serverList = decoded;
          } else if (decoded is Map) {
            if (decoded.containsKey('patients')) {
              serverList = decoded['patients'] as List<dynamic>? ?? [];
            } else if (decoded.containsKey('data')) {
              serverList = decoded['data'] as List<dynamic>? ?? [];
            }
          }
          final serverMaps =
              serverList.map((e) => e as Map<String, dynamic>).toList();
          final Set<String> serverNames =
              serverMaps.map((p) => p['name']?.toString() ?? '').toSet();
          final filteredLocal =
              local.where((p) => !serverNames.contains(p['name'])).toList();
          return [...filteredLocal, ...serverMaps];
        }
      } catch (_) {}
      return local;
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getPatientById(String id) async {
    try {
      final response = await _getAuth('/patients/$id');
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    
    // Fallback to local
    final local = await _getLocalPatients();
    return local.firstWhere(
      (p) => (p['id']?.toString() ?? p['_id']?.toString()) == id,
      orElse: () => throw Exception('Patient not found'),
    );
  }

  Future<List<Map<String, dynamic>>> getPatientAnalyses(String patientId) async {
    try {
      final response = await _getAuth('/patients/$patientId/analyses');
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => e as Map<String, dynamic>).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>> updatePatient(
      String id, Map<String, dynamic> data) async {
    try {
      final response = await _putAuth('/patients/$id', data);
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {...data, 'id': id};
  }

  Future<bool> deletePatient(String id) async {
    await _deleteLocalPatient(id);
    try {
      final response = await _deleteAuth('/patients/$id');
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (_) {
      return true; // already deleted locally
    }
  }

  // ── History ───────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getHistory() async {
    try {
      final local = await _getLocalPatients();
      List<Map<String, dynamic>> serverMaps = [];
      bool success = false;

      try {
        final response = await _getAuth('/history');
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          List<dynamic> serverList = [];
          if (decoded is List) {
            serverList = decoded;
          } else if (decoded is Map) {
            if (decoded.containsKey('history')) {
              serverList = decoded['history'] as List<dynamic>? ?? [];
            } else if (decoded.containsKey('data')) {
              serverList = decoded['data'] as List<dynamic>? ?? [];
            } else if (decoded.containsKey('analyses')) {
              serverList = decoded['analyses'] as List<dynamic>? ?? [];
            }
          }
          serverMaps = serverList.map((e) => e as Map<String, dynamic>).toList();
          success = true;
        }
      } catch (_) {}

      if (!success || (serverMaps.isEmpty && local.isEmpty)) {
        // Fallback to patients list if history endpoint is missing or returns nothing
        final patients = await getPatients();
        if (patients.isNotEmpty) {
          return patients;
        }
      }

      final Set<String> serverIds = serverMaps.map((p) => p['id']?.toString() ?? '').toSet();
      final filteredLocal = local.where((p) => !serverIds.contains(p['id']?.toString())).toList();
      return [...filteredLocal, ...serverMaps];
    } catch (e) {
      return [];
    }
  }

  // ── Backward compat ───────────────────────────────────────────────────────
  Future<Map<String, dynamic>> registerPatientWithAnalysis(
      Map<String, dynamic> data) async {
    try {
      await _saveLocalPatient(data);
      final response = await _postAuth('/patients', data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': jsonDecode(response.body)};
      }
      return {'success': true, 'data': data, 'offline': true};
    } catch (_) {
      return {'success': true, 'data': data, 'offline': true};
    }
  }

  Future<Map<String, int>> getCryDistribution() async {
    final prefs = await SharedPreferences.getInstance();
    final countsString = prefs.getString('cry_distribution');
    if (countsString != null) {
      final Map<String, dynamic> raw = jsonDecode(countsString);
      return raw.map((k, v) => MapEntry(k, v as int));
    }
    // Default starting distribution for the dashboard showing some realistic demo data
    return {'Hunger': 24, 'Pain': 5, 'Discomfort': 18, 'Sleep': 32, 'Normal': 120};
  }

  Future<void> updateCryDistribution(Map<String, int> counts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cry_distribution', jsonEncode(counts));
  }
}
