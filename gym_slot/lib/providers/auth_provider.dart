import 'package:flutter/material.dart';
import 'package:gym_slot/core/network/api_client.dart';
import 'package:gym_slot/models/user.dart';
import 'package:gym_slot/features/authentication/data/google_auth_service.dart';

/// Provider untuk manajemen auth state.
/// Menyimpan session token dan user data.
class AuthProvider extends ChangeNotifier {
  final ApiClient _apiClient;
  String? _sessionToken;
  User? _user;
  bool _isLoading = false;

  String? get sessionToken => _sessionToken;
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _sessionToken != null;

  AuthProvider(this._apiClient);

  /// Login dengan Google ID token.
  Future<bool> signInWithGoogle(String idToken) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiClient.call(
        'auth.google',
        {},
        idToken: idToken,
      );

      if (response['success'] == true) {
        final data = (response['data'] as Map<String, dynamic>?) ?? {};
        _sessionToken = data['session_token'] as String?;
        // Backend mengembalikan field user di root data (Go) atau di
        // data['user'] (Apps Script). Terima keduanya.
        final userJson = (data['user'] as Map<String, dynamic>?) ?? data;
        _user = User.fromJson(userJson);
        SessionTokenHolder.token = _sessionToken;
        _saveSession();
        return true;
      } else {
        _handleError(response);
        return false;
      }
    } catch (e) {
      debugPrint('SignIn error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login manual untuk development/testing.
  void signInWithUser(User user, String token) {
    _user = user;
    _sessionToken = token;
    notifyListeners();
  }

  /// Logout dan hapus session.
  Future<void> logout() async {
    if (_sessionToken != null) {
      try {
        await _apiClient.call('auth.logout', {}, sessionToken: _sessionToken);
      } catch (e) {
        debugPrint('Logout error: $e');
      }
    }
    _sessionToken = null;
    _user = null;
    SessionTokenHolder.token = null;
    _clearSession();
    try {
      await GoogleAuthService().signOut();
    } catch (e) {
      debugPrint('Google sign-out error: $e');
    }
    notifyListeners();
  }

  /// Ambil profil user saat ini.
  Future<User?> me() async {
    if (_sessionToken == null) return null;

    try {
      final response = await _apiClient.call(
        'auth.me',
        {},
        sessionToken: _sessionToken,
      );

      if (response['success'] == true) {
        final data = (response['data'] as Map<String, dynamic>?) ?? {};
        final userJson = (data['user'] as Map<String, dynamic>?) ?? data;
        _user = User.fromJson(userJson);
        return _user;
      }
    } catch (e) {
      debugPrint('Me error: $e');
      // Session mungkin expired
      await logout();
    }
    return null;
  }

  void _saveSession() {
    // Token sengaja tidak dicetak ke log perangkat.
  }

  void _clearSession() {
    // Session hanya hidup selama proses aplikasi.
  }

  void _handleError(Map<String, dynamic> response) {
    final error = response['error'];
    if (error != null) {
      debugPrint('API Error: ${error['code']} - ${error['message']}');
    }
  }
}
