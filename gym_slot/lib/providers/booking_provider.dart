import 'package:flutter/material.dart';
import 'package:gym_slot/core/network/api_client.dart';
import 'package:gym_slot/models/attendance.dart';
import 'package:gym_slot/models/booking.dart';
import 'package:gym_slot/models/schedule.dart';

/// Provider booking, kehadiran, dan pengaturan gym (Phase 4).
///
/// Catatan bentuk respons: backend Go mengembalikan baris hasil INSERT/SELECT
/// langsung di `data` (bukan dibungkus `{booking: ...}`). Helper [_obj] menerima
/// dua bentuk sekaligus supaya klien tetap kompatibel dengan Apps Script.
class BookingProvider extends ChangeNotifier {
  final ApiClient _apiClient;

  BookingProvider(this._apiClient);

  String? _lastError;
  String? get lastError => _lastError;

  Map<String, dynamic>? _obj(Map<String, dynamic> response, String key) {
    final data = response['data'];
    if (data is! Map) return null;
    final nested = data[key];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return Map<String, dynamic>.from(data);
  }

  void _setError(Map<String, dynamic> response) {
    final err = response['error'];
    if (err is Map) {
      _lastError = err['message'] as String? ?? err['code'] as String?;
    } else {
      _lastError = null;
    }
  }

  // ---------- Jadwal (dibaca member sebelum booking) ----------

  List<Schedule> _schedules = [];
  List<Schedule> get schedules => _schedules;

  bool _schedulesLoading = false;
  bool get schedulesLoading => _schedulesLoading;

  /// Muat jadwal satu tanggal (opsional; tanpa tanggal = semua jadwal).
  Future<void> loadSchedules(String gymId, {String? date}) async {
    _schedulesLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final response = await _apiClient.call('schedules.list', {
        'gym_id': gymId,
        if (date != null && date.isNotEmpty) 'schedule_date': date,
      });
      if (response['success'] == true) {
        final list = response['data']['schedules'] as List<dynamic>? ?? [];
        _schedules = list.map((e) => Schedule.fromJson(e)).toList();
      } else {
        _setError(response);
        _schedules = [];
      }
    } catch (e) {
      debugPrint('loadSchedules exception: $e');
      _lastError = 'Gagal memuat jadwal';
      _schedules = [];
    } finally {
      _schedulesLoading = false;
      notifyListeners();
    }
  }

  // ---------- Bookings ----------

  List<Booking> _bookings = [];
  List<Booking> get bookings => _bookings;

  bool _bookingsLoading = false;
  bool get bookingsLoading => _bookingsLoading;

  /// Booking aktif milik member yang login, urut tanggal terdekat.
  List<Booking> get upcomingBookings {
    final list = _bookings.where((b) => b.isActive && !b.isPast).toList();
    list.sort((a, b) {
      final da = a.scheduleDate ?? '';
      final db = b.scheduleDate ?? '';
      final cmp = da.compareTo(db);
      if (cmp != 0) return cmp;
      return (a.startTime ?? '').compareTo(b.startTime ?? '');
    });
    return list;
  }

  /// Booking selesai / dibatalkan / kedaluwarsa, terbaru dulu.
  List<Booking> get pastBookings =>
      _bookings.where((b) => !b.isActive || b.isPast).toList();

  /// Muat semua booking (staff).
  Future<void> loadBookings(String gymId) async {
    _bookingsLoading = true;
    try {
      final response = await _apiClient.call('bookings.list', {
        'gym_id': gymId,
      });
      if (response['success'] == true) {
        final list = response['data']['bookings'] as List<dynamic>? ?? [];
        _bookings = list.map((e) => Booking.fromJson(e)).toList();
        _lastError = null;
      } else {
        _setError(response);
      }
    } catch (e) {
      debugPrint('loadBookings exception: $e');
      _lastError = 'Gagal memuat booking';
    } finally {
      _bookingsLoading = false;
      notifyListeners();
    }
  }

  /// Muat booking milik member yang sedang login.
  Future<void> loadMyBookings(String gymId) async {
    _bookingsLoading = true;
    try {
      final response = await _apiClient.call('bookings.my', {'gym_id': gymId});
      if (response['success'] == true) {
        final list = response['data']['bookings'] as List<dynamic>? ?? [];
        _bookings = list.map((e) => Booking.fromJson(e)).toList();
        _lastError = null;
      } else {
        _setError(response);
        _bookings = [];
      }
    } catch (e) {
      debugPrint('loadMyBookings exception: $e');
      _lastError = 'Gagal memuat booking';
    } finally {
      _bookingsLoading = false;
      notifyListeners();
    }
  }

  /// Booking aktif untuk jadwal tertentu (dipakai menandai slot "sudah dibooking").
  Booking? activeBookingForSchedule(String scheduleId) {
    for (final b in _bookings) {
      if (b.scheduleId == scheduleId && b.isActive && !b.isPast) return b;
    }
    return null;
  }

  /// Buat booking. Error backend (CAPACITY_FULL, DUPLICATE_BOOKING,
  /// PERMISSION_DENIED, dll) tersedia lewat [lastError].
  Future<Booking?> createBooking({
    required String gymId,
    required String scheduleId,
    String? memberId,
  }) async {
    _lastError = null;
    try {
      final response = await _apiClient.call('bookings.create', {
        'gym_id': gymId,
        'schedule_id': scheduleId,
        if (memberId != null && memberId.isNotEmpty) 'member_id': memberId,
      });
      if (response['success'] == true) {
        final obj = _obj(response, 'booking');
        if (obj == null) {
          _lastError = 'Respons booking tidak valid';
          return null;
        }
        final booking = Booking.fromJson(obj);
        _bookings.add(booking);
        notifyListeners();
        return booking;
      }
      _setError(response);
    } catch (e) {
      debugPrint('createBooking exception: $e');
      _lastError = 'Gagal membuat booking';
    }
    notifyListeners();
    return null;
  }

  /// Batalkan booking. Backend mengembalikan {booking_id, booking_status},
  /// jadi baris lokal diperbarui tanpa perlu memuat ulang seluruh daftar.
  Future<bool> cancelBooking({
    required String gymId,
    required String bookingId,
  }) async {
    _lastError = null;
    try {
      final response = await _apiClient.call('bookings.cancel', {
        'gym_id': gymId,
        'booking_id': bookingId,
      });
      if (response['success'] == true) {
        final idx = _bookings.indexWhere((b) => b.bookingId == bookingId);
        if (idx >= 0) {
          _bookings[idx] = _bookings[idx].copyWith(
            bookingStatus: 'Cancelled',
            cancelledAt: DateTime.now().toUtc().toIso8601String(),
          );
        }
        notifyListeners();
        return true;
      }
      _setError(response);
    } catch (e) {
      debugPrint('cancelBooking exception: $e');
      _lastError = 'Gagal membatalkan booking';
    }
    notifyListeners();
    return false;
  }

  // ---------- Attendance ----------

  List<Attendance> _attendance = [];
  List<Attendance> get attendance => _attendance;

  /// Muat daftar kehadiran (staff).
  Future<void> loadAttendance(String gymId) async {
    try {
      final response = await _apiClient.call('attendance.list', {
        'gym_id': gymId,
      });
      if (response['success'] == true) {
        final list = response['data']['attendance'] as List<dynamic>? ?? [];
        _attendance = list.map((e) => Attendance.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('loadAttendance exception: $e');
    }
    notifyListeners();
  }

  /// Riwayat check-in milik member aktif, dibatasi di backend berdasarkan sesi.
  Future<void> loadMyAttendance(String gymId) async {
    try {
      final response = await _apiClient.call('attendance.my', {
        'gym_id': gymId,
      });
      if (response['success'] == true) {
        final list = response['data']['attendance'] as List<dynamic>? ?? [];
        _attendance = list.map((e) => Attendance.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('loadMyAttendance exception: $e');
    }
    notifyListeners();
  }

  /// Check-in manual.
  Future<Attendance?> checkIn({
    required String gymId,
    required String memberId,
    String? bookingId,
    String method = 'manual',
  }) async {
    _lastError = null;
    try {
      final response = await _apiClient.call('attendance.checkin', {
        'gym_id': gymId,
        'member_id': memberId,
        if (bookingId != null && bookingId.isNotEmpty) 'booking_id': bookingId,
        'attendance_method': method,
      });
      if (response['success'] == true) {
        final obj = _obj(response, 'attendance');
        if (obj == null) return null;
        final att = Attendance.fromJson(obj);
        _attendance.add(att);
        notifyListeners();
        return att;
      }
      _setError(response);
    } catch (e) {
      debugPrint('checkIn exception: $e');
      _lastError = 'Gagal check-in';
    }
    notifyListeners();
    return null;
  }

  // ---------- Gym Settings ----------

  Map<String, String> _settings = {};
  Map<String, String> get settings => _settings;

  /// Muat pengaturan gym.
  Future<void> loadSettings(String gymId) async {
    try {
      final response = await _apiClient.call('settings.get', {'gym_id': gymId});
      if (response['success'] == true) {
        final raw =
            response['data']['settings'] as Map<dynamic, dynamic>? ?? {};
        _settings = raw.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    } catch (e) {
      debugPrint('loadSettings exception: $e');
    }
    notifyListeners();
  }

  /// Perbarui pengaturan gym (owner only di backend).
  Future<bool> updateSettings({
    required String gymId,
    required Map<String, String> updates,
  }) async {
    _lastError = null;
    try {
      final response = await _apiClient.call('settings.update', {
        'gym_id': gymId,
        'settings': updates,
      });
      if (response['success'] == true) {
        final raw =
            response['data']['settings'] as Map<dynamic, dynamic>? ?? {};
        _settings = raw.map((k, v) => MapEntry(k.toString(), v.toString()));
        notifyListeners();
        return true;
      }
      _setError(response);
    } catch (e) {
      debugPrint('updateSettings exception: $e');
      _lastError = 'Gagal menyimpan pengaturan';
    }
    notifyListeners();
    return false;
  }
}
