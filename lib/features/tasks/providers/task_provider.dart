import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ClinicalTask {
  final String id;
  final String title;
  final String description;
  final String patientName;
  bool isCompleted;
  final DateTime dueDate;

  ClinicalTask({
    required this.id,
    required this.title,
    required this.description,
    required this.patientName,
    this.isCompleted = false,
    required this.dueDate,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'patientName': patientName,
    'isCompleted': isCompleted,
    'dueDate': dueDate.toIso8601String(),
  };

  factory ClinicalTask.fromJson(Map<String, dynamic> json) => ClinicalTask(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    patientName: json['patientName'],
    isCompleted: json['isCompleted'] ?? false,
    dueDate: DateTime.parse(json['dueDate']),
  );
}

class TaskProvider extends ChangeNotifier {
  List<ClinicalTask> _tasks = [];
  bool _isLoading = false;

  List<ClinicalTask> get tasks => _tasks;
  List<ClinicalTask> get activeTasks => _tasks.where((t) => !t.isCompleted).toList();
  bool get isLoading => _isLoading;

  TaskProvider() {
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? tasksJson = prefs.getString('clinical_tasks');
      if (tasksJson != null) {
        final List<dynamic> decoded = jsonDecode(tasksJson);
        _tasks = decoded.map((e) => ClinicalTask.fromJson(e)).toList();
      } else {
        // Initialize with default tasks if empty
        _tasks = [
          ClinicalTask(
            id: '1',
            title: 'Vital Sign Calibration',
            description: 'Recalibrate sensors for patient Baby J.',
            patientName: 'Baby J',
            dueDate: DateTime.now().add(const Duration(hours: 2)),
          ),
          ClinicalTask(
            id: '2',
            title: 'Analyze Night Shift Log',
            description: 'Review cry frequency from 00:00 to 06:00.',
            patientName: 'System',
            dueDate: DateTime.now().add(const Duration(hours: 5)),
          ),
        ];
        _saveTasks();
      }
    } catch (e) {
      debugPrint('Error loading tasks: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = jsonEncode(_tasks.map((t) => t.toJson()).toList());
      await prefs.setString('clinical_tasks', encoded);
    } catch (e) {
      debugPrint('Error saving tasks: $e');
    }
  }

  void toggleTaskStatus(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _tasks[index].isCompleted = !_tasks[index].isCompleted;
      _saveTasks();
      notifyListeners();
    }
  }

  void addTask(ClinicalTask task) {
    _tasks.add(task);
    _saveTasks();
    notifyListeners();
  }
}
