import 'package:flutter/foundation.dart';
import '../../../services/api_service.dart';

enum UploadStatus { idle, picked, uploading, processing, done, error }

class UploadProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  UploadStatus _status = UploadStatus.idle;
  String? _fileName;
  Uint8List? _fileBytes;
  double _progress = 0.0;
  Map<String, dynamic>? _result;
  String? _error;

  // Baby info
  String babyName = '';
  String babyAge = '';
  String patientId = '';

  UploadStatus get status => _status;
  String? get fileName => _fileName;
  Uint8List? get fileBytes => _fileBytes;
  double get progress => _progress;
  Map<String, dynamic>? get result => _result;
  String? get error => _error;

  bool get hasFile => _fileBytes != null;

  void setFile(Uint8List bytes, String name) {
    _fileBytes = bytes;
    _fileName = name;
    _status = UploadStatus.picked;
    _error = null;
    notifyListeners();
  }

  void clearFile() {
    _fileBytes = null;
    _fileName = null;
    _status = UploadStatus.idle;
    _error = null;
    _progress = 0;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> analyze() async {
    if (_fileBytes == null || _fileName == null) return null;

    _status = UploadStatus.uploading;
    _progress = 0.0;
    _error = null;
    notifyListeners();

    try {
      // Simulate upload progress
      for (double p = 0.1; p <= 0.7; p += 0.1) {
        await Future.delayed(const Duration(milliseconds: 120));
        _progress = p;
        notifyListeners();
      }

      _status = UploadStatus.processing;
      notifyListeners();

      final apiResult = await _api.analyzeAudioUpload(
        audioBytes: _fileBytes!,
        fileName: _fileName!,
        patientId: patientId.isNotEmpty ? patientId : null,
      );

      _progress = 1.0;
      _result = {
        ...apiResult,
        if (babyName.isNotEmpty) 'name': babyName,
        if (babyAge.isNotEmpty) 'age': babyAge,
        'file_name': _fileName,
      };

      _status = UploadStatus.done;
      notifyListeners();
      return _result;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _status = UploadStatus.error;
      notifyListeners();
      return null;
    }
  }

  void reset() {
    _status = UploadStatus.idle;
    _fileBytes = null;
    _fileName = null;
    _progress = 0;
    _result = null;
    _error = null;
    babyName = '';
    babyAge = '';
    patientId = '';
    notifyListeners();
  }
}
