import 'package:flutter/foundation.dart';
import '../../../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AuthStatus _status = AuthStatus.unknown;
  Map<String, dynamic>? _user;
  String? _error;

  AuthStatus get status => _status;
  Map<String, dynamic>? get user => _user;
  String? get error => _error;
  bool get isLoading => _status == AuthStatus.unknown;

  AuthProvider() {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await _authService.isLoggedIn();
    _user = await _authService.getUserData();
    _status = loggedIn ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _error = null;
    notifyListeners();

    final result = await _authService.login(email, password);
    if (result['success'] == true) {
      _user = result['user'] as Map<String, dynamic>?;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } else {
      _error = result['message']?.toString() ?? 'Login failed';
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    _error = null;
    notifyListeners();

    final result = await _authService.register(name, email, password);
    if (result['success'] == false) {
      _error = result['message']?.toString() ?? 'Registration failed';
      notifyListeners();
    }
    return result;
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _error = null;
    notifyListeners();
  }
}
