import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class AuthService {
  static const String _tokenKey = 'nc_token';
  static const String _userKey = 'nc_user';

  // Checking if logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_tokenKey);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('${Constants.apiBaseUrl}/auth/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.body.isEmpty) {
        return {'success': false, 'message': 'Empty response from server'};
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        final token = data['token']?.toString();
        if (token != null) {
          await prefs.setString(_tokenKey, token);
          if (data['user'] != null) {
            await prefs.setString(_userKey, jsonEncode(data['user']));
          }
          return {'success': true, 'user': data['user']};
        }
        return {'success': false, 'message': 'Token missing in response'};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Login failed (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Register
  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    final url = Uri.parse('${Constants.apiBaseUrl}/auth/register');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );

      if (response.body.isEmpty) {
        return {'success': false, 'message': 'Empty response from server'};
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || (response.statusCode == 200 && data['success'] == true)) {
        return {'success': true, 'message': data['message'] ?? 'Registration successful'};
      } else {
        return {'success': false, 'message': data['error'] ?? data['message'] ?? 'Registration failed (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    
    if (token != null) {
      try {
        await http.post(
          Uri.parse('${Constants.apiBaseUrl}/auth/logout'),
          headers: {'Authorization': 'Bearer $token'},
        );
      } catch (e) {
        // Ignore network errors on logout
      }
    }
    
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson == null) return null;
    try {
      return jsonDecode(userJson) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
