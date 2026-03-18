/// Structured model representing a single cry analysis result.
///
/// Stores the full probability distribution across all four emotion classes
/// instead of just the dominant label, enabling accurate UI rendering and
/// history tracking.
class CryInsightModel {
  final double hungerProb;
  final double painProb;
  final double sleepProb;
  final double discomfortProb;
  final String dominantLabel;
  final double confidence;
  final DateTime timestamp;
  final String sessionId;
  final String source; // 'live' or 'upload'

  const CryInsightModel({
    required this.hungerProb,
    required this.painProb,
    required this.sleepProb,
    required this.discomfortProb,
    required this.dominantLabel,
    required this.confidence,
    required this.timestamp,
    this.sessionId = '',
    this.source = 'live',
  });

  // ── Percentage helpers (0-100 int) ────────────────────────────────────────

  int get hungerPercent => (hungerProb * 100).round();
  int get painPercent => (painProb * 100).round();
  int get sleepPercent => (sleepProb * 100).round();
  int get discomfortPercent => (discomfortProb * 100).round();
  int get confidencePercent => (confidence * 100).round();

  String get hungerFormatted => '$hungerPercent%';
  String get painFormatted => '$painPercent%';
  String get sleepFormatted => '$sleepPercent%';
  String get discomfortFormatted => '$discomfortPercent%';
  String get confidenceFormatted => '$confidencePercent%';

  // ── Serialization ─────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'hunger_prob': hungerProb,
        'pain_prob': painProb,
        'sleep_prob': sleepProb,
        'discomfort_prob': discomfortProb,
        'dominant_label': dominantLabel,
        'confidence': confidence,
        'timestamp': timestamp.toIso8601String(),
        'session_id': sessionId,
        'source': source,
      };

  factory CryInsightModel.fromJson(Map<String, dynamic> json) {
    return CryInsightModel(
      hungerProb: _toDouble(json['hunger_prob'] ?? json['hunger'] ?? 0),
      painProb: _toDouble(json['pain_prob'] ?? json['pain'] ?? 0),
      sleepProb: _toDouble(json['sleep_prob'] ?? json['sleep'] ?? 0),
      discomfortProb:
          _toDouble(json['discomfort_prob'] ?? json['discomfort'] ?? 0),
      dominantLabel: (json['dominant_label'] ??
              json['cry_type'] ??
              json['cryType'] ??
              'Unknown')
          .toString(),
      confidence: _toDouble(json['confidence'] ?? 0),
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      sessionId: json['session_id']?.toString() ?? '',
      source: json['source']?.toString() ?? 'live',
    );
  }

  /// Parse a backend result that may have flat probabilities or a single
  /// dominant label. Handles both `{hunger: 0.32, pain: ...}` probability maps
  /// and legacy `{cry_type: "Hunger", confidence: 0.85}` responses.
  factory CryInsightModel.fromApiResult(
    Map<String, dynamic> result, {
    String sessionId = '',
    String source = 'live',
  }) {
    // Check if full probability distribution is provided
    final hasDistribution = result.containsKey('hunger') ||
        result.containsKey('hunger_prob') ||
        result.containsKey('probabilities');

    double hunger, pain, sleep, discomfort;

    if (hasDistribution) {
      final probs = result['probabilities'] as Map<String, dynamic>? ?? result;
      hunger = _toDouble(probs['hunger'] ?? probs['hunger_prob'] ?? 0);
      pain = _toDouble(probs['pain'] ?? probs['pain_prob'] ?? 0);
      sleep = _toDouble(probs['sleep'] ?? probs['sleep_prob'] ?? 0);
      discomfort =
          _toDouble(probs['discomfort'] ?? probs['discomfort_prob'] ?? 0);

      // Normalize if values are 0-100 range instead of 0-1
      if (hunger > 1 || pain > 1 || sleep > 1 || discomfort > 1) {
        hunger /= 100;
        pain /= 100;
        sleep /= 100;
        discomfort /= 100;
      }
    } else {
      // Legacy format: single cry_type + confidence
      final cryType = (result['cry_type'] ?? result['cryType'] ?? '')
          .toString()
          .toLowerCase();
      final conf = _toDouble(result['confidence'] ?? 0);
      final normalizedConf = conf > 1 ? conf / 100.0 : conf;

      // Distribute remaining probability realistically
      final remaining = 1.0 - normalizedConf;
      final third = remaining / 3.0;

      hunger = cryType.contains('hunger') ? normalizedConf : third;
      pain = (cryType.contains('pain') || cryType.contains('distress'))
          ? normalizedConf
          : third;
      sleep = cryType.contains('sleep') ? normalizedConf : third;
      discomfort = cryType.contains('discomfort') ? normalizedConf : third;

      // If no type matched, distribute evenly
      if (!cryType.contains('hunger') &&
          !cryType.contains('pain') &&
          !cryType.contains('distress') &&
          !cryType.contains('sleep') &&
          !cryType.contains('discomfort')) {
        hunger = 0.25;
        pain = 0.25;
        sleep = 0.25;
        discomfort = 0.25;
      }
    }

    // Determine dominant label
    final entries = {
      'Hunger': hunger,
      'Pain': pain,
      'Sleep': sleep,
      'Discomfort': discomfort,
    };
    final dominant =
        entries.entries.reduce((a, b) => a.value >= b.value ? a : b);

    return CryInsightModel(
      hungerProb: hunger,
      painProb: pain,
      sleepProb: sleep,
      discomfortProb: discomfort,
      dominantLabel: result['cry_type']?.toString() ??
          result['cryType']?.toString() ??
          dominant.key,
      confidence: dominant.value,
      timestamp: DateTime.now(),
      sessionId: sessionId,
      source: source,
    );
  }

  /// Create an empty/idle insight model.
  factory CryInsightModel.empty() => CryInsightModel(
        hungerProb: 0,
        painProb: 0,
        sleepProb: 0,
        discomfortProb: 0,
        dominantLabel: '',
        confidence: 0,
        timestamp: DateTime.now(),
      );

  bool get isEmpty => dominantLabel.isEmpty && confidence == 0;

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    if (value is num) return value.toDouble();
    return 0.0;
  }

  @override
  String toString() =>
      'CryInsight($dominantLabel $confidenceFormatted | H:$hungerFormatted P:$painFormatted S:$sleepFormatted D:$discomfortFormatted)';
}
