import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Constants {
  Constants._();

  // ── Backend ───────────────────────────────────────────────────────────────
  static String get _defaultApiBaseUrl {
    // Using deployed Vercel hosted backend
    return 'https://node-backend-eta-eight.vercel.app/api';
  }
  
  static String _apiBaseUrl = _defaultApiBaseUrl;
  static String get apiBaseUrl => _apiBaseUrl;

  static Future<void> loadApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _apiBaseUrl = prefs.getString('api_base_url') ?? _defaultApiBaseUrl;
  }

  static Future<void> saveApiBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', url);
    _apiBaseUrl = url;
  }

  // ── App Meta ──────────────────────────────────────────────────────────────
  static const String appVersion = '2.0.0';
  static const String appName    = 'NeuroCry AI';

  // ── Named Routes ──────────────────────────────────────────────────────────
  static const String loginRoute      = '/login';
  static const String registerRoute   = '/register';
  static const String dashboardRoute  = '/dashboard';
  static const String uploadRoute     = '/upload';
  static const String liveFeedRoute = '/live-feed';
  static const String liveCaptureRoute = '/live-capture';
  static const String registrationRoute = '/registration';
  static const String walkthroughRoute = '/walkthrough';
  static const String tasksRoute        = '/tasks';
  static const String processingRoute = '/processing';
  static const String resultRoute     = '/result';
  static const String profileRoute    = '/profile';
  static const String historyRoute    = '/history';
}