import 'package:flutter/material.dart';
import 'package:gym_slot/core/network/api_client.dart';
import 'package:gym_slot/models/gym.dart';

/// Provider untuk manajemen gym.
class GymProvider extends ChangeNotifier {
  final ApiClient _apiClient;
  List<Gym> _gyms = [];
  bool _isLoading = false;
  String? _lastError;

  List<Gym> get gyms => _gyms;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  GymProvider(this._apiClient);

  /// Muat daftar gym untuk user yang sedang login.
  Future<void> loadGyms() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Get session token from AuthProvider
      final response = await _apiClient.call('gyms.list', {});

      if (response['success'] == true) {
        final List<dynamic> gymsData = response['data']['gyms'] ?? [];
        _gyms = gymsData.map((g) => Gym.fromJson(g)).toList();
      }
    } catch (e) {
      debugPrint('Load gyms error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Buat gym baru.
  Future<Gym?> createGym({
    required String gymName,
    String? address,
    String? phone,
    String? contactEmail,
    String? timezone,
  }) async {
    _lastError = null;
    try {
      final response = await _apiClient.call('gyms.create', {
        // Go memakai `name`, Apps Script memakai `gym_name`; kirim keduanya.
        'name': gymName,
        'gym_name': gymName,
        'address': address,
        'phone': phone,
        'contact_email': contactEmail,
        'timezone': timezone,
      });

      if (response['success'] == true) {
        final data = (response['data'] as Map<String, dynamic>?) ?? {};
        final gymJson = (data['gym'] as Map<String, dynamic>?) ?? data;
        final gym = Gym.fromJson(gymJson);
        _gyms.add(gym);
        notifyListeners();
        return gym;
      }
      _setError(response);
    } catch (e) {
      debugPrint('Create gym error: $e');
      _lastError = e.toString();
    }
    notifyListeners();
    return null;
  }

  void _setError(Map<String, dynamic> response) {
    final err = response['error'];
    if (err is Map) {
      _lastError = err['message'] as String? ?? err['code'] as String?;
    } else {
      _lastError = null;
    }
  }
}
