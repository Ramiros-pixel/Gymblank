import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Data aplikasi disimpan di SQLite privat pada perangkat. Tidak ada request
/// jaringan; database ikut terhapus jika aplikasi di-uninstall.
class SessionTokenHolder {
  SessionTokenHolder._();
  static String? token;
}

class ApiConfig {
  static const String apiUrl = String.fromEnvironment('GYMSLOT_API_URL');
  static const String googleClientId = String.fromEnvironment(
    'GYMSLOT_GOOGLE_CLIENT_ID',
  );
  static bool get isConfigured =>
      apiUrl.isNotEmpty && googleClientId.isNotEmpty;
}

class ApiClient {
  Database? _database;
  final String? baseUrl;

  ApiClient([this.baseUrl]);

  Future<Database> get _db async => _database ??= await _open();

  Future<Database> _open() async {
    final root = await getDatabasesPath();
    return openDatabase(
      p.join(root, 'gymslot_local.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE records (collection TEXT NOT NULL, id TEXT NOT NULL, gym_id TEXT, json TEXT NOT NULL, PRIMARY KEY(collection, id))',
        );
        await db.execute(
          'CREATE INDEX records_gym ON records(collection, gym_id)',
        );
      },
    );
  }

  Future<Map<String, dynamic>> call(
    String action,
    Map<String, dynamic> payload, {
    String? sessionToken,
    String? idToken,
  }) async {
    if (baseUrl != null && baseUrl!.isNotEmpty) {
      final response = await http.post(
        Uri.parse(baseUrl!),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': action,
          'version': 'v1',
          'request_id': DateTime.now().microsecondsSinceEpoch.toString(),
          'payload': payload,
          'auth': {
            'session_token': sessionToken ?? SessionTokenHolder.token,
            'id_token': idToken,
          },
        }),
      );
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final db = await _db;
    final now = DateTime.now().toUtc().toIso8601String();
    String id(String prefix) =>
        '${prefix}_${DateTime.now().microsecondsSinceEpoch}';
    Map<String, dynamic> ok(Object? data) => {'success': true, 'data': data};
    Map<String, dynamic> fail(String message) => {
      'success': false,
      'error': {'code': 'LOCAL_ERROR', 'message': message},
    };
    Future<List<Map<String, dynamic>>> rows(
      String table, {
      String? gymId,
    }) async {
      final found = await db.query(
        'records',
        where: gymId == null
            ? 'collection = ?'
            : 'collection = ? AND gym_id = ?',
        whereArgs: gymId == null ? [table] : [table, gymId],
      );
      return found
          .map(
            (r) => Map<String, dynamic>.from(
              jsonDecode(r['json'] as String) as Map,
            ),
          )
          .toList();
    }

    Future<void> save(
      String table,
      String key,
      Map<String, dynamic> value,
    ) async {
      await db.insert('records', {
        'collection': table,
        'id': key,
        'gym_id': value['gym_id'],
        'json': jsonEncode(value),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    Future<Map<String, dynamic>?> one(String table, String key) async {
      final found = await db.query(
        'records',
        where: 'collection = ? AND id = ?',
        whereArgs: [table, key],
        limit: 1,
      );
      if (found.isEmpty) return null;
      return Map<String, dynamic>.from(
        jsonDecode(found.first['json'] as String) as Map,
      );
    }

    Future<Map<String, dynamic>> listing(
      String table,
      String resultKey,
    ) async =>
        ok({resultKey: await rows(table, gymId: payload['gym_id'] as String?)});
    Map<String, dynamic> make(String prefix, Map<String, dynamic> fields) => {
      '${prefix}_id': id(prefix),
      ...fields,
      'created_at': now,
      'updated_at': now,
    };

    try {
      switch (action) {
        case 'gyms.list':
          return await listing('gyms', 'gyms');
        case 'gyms.create':
          final gym = make('gym', {
            'gym_name': payload['gym_name'] ?? payload['name'] ?? 'Gym Baru',
            'address': payload['address'],
            'phone': payload['phone'],
            'contact_email': payload['contact_email'],
            'timezone': payload['timezone'] ?? 'Asia/Jakarta',
            'owner_user_id': 'local-user',
            'gym_status': 'Active',
            'role': 'Owner',
            'membership_status': 'Active',
          });
          await save('gyms', gym['gym_id'] as String, gym);
          return ok({'gym': gym});
        case 'members.list':
          return await listing('members', 'members');
        case 'members.create':
          final member = make('member', {
            'gym_id': payload['gym_id'],
            'user_id': payload['user_id'],
            'full_name': payload['full_name'] ?? '',
            'email': payload['email'],
            'phone': payload['phone'],
            'join_date': now.substring(0, 10),
            'membership_status': 'Active',
          });
          await save('members', member['member_id'] as String, member);
          return ok({'member': member});
        case 'facilities.list':
          return await listing('facilities', 'facilities');
        case 'facilities.create':
          final facility = make('facility', {
            'gym_id': payload['gym_id'],
            'facility_name': payload['facility_name'] ?? '',
            'description': payload['description'],
            'capacity': payload['capacity'] ?? 1,
            'status': 'Active',
          });
          await save('facilities', facility['facility_id'] as String, facility);
          return ok({'facility': facility});
        case 'schedules.list':
          final list = await rows(
            'schedules',
            gymId: payload['gym_id'] as String?,
          );
          final date = payload['schedule_date'];
          final filtered = date == null
              ? list
              : list.where((r) => r['schedule_date'] == date).toList();
          for (final s in filtered) {
            final f = await one(
              'facilities',
              s['facility_id'] as String? ?? '',
            );
            s['facility_name'] = f?['facility_name'];
            s['remaining'] =
                (s['capacity'] as num? ?? 1).toInt() -
                (await rows('bookings', gymId: s['gym_id'] as String?))
                    .where(
                      (b) =>
                          b['schedule_id'] == s['schedule_id'] &&
                          b['booking_status'] != 'Cancelled',
                    )
                    .length;
          }
          return ok({'schedules': filtered});
        case 'schedules.create':
          final facility = await one(
            'facilities',
            payload['facility_id'] as String? ?? '',
          );
          final schedule = make('schedule', {
            'gym_id': payload['gym_id'],
            'facility_id': payload['facility_id'],
            'facility_name': facility?['facility_name'],
            'schedule_date': payload['schedule_date'],
            'start_time': payload['start_time'],
            'end_time': payload['end_time'],
            'capacity': payload['capacity'] ?? 1,
            'status': 'Active',
          });
          await save('schedules', schedule['schedule_id'] as String, schedule);
          return ok({'schedule': schedule});
        case 'bookings.list':
        case 'bookings.my':
          final list = await rows(
            'bookings',
            gymId: payload['gym_id'] as String?,
          );
          for (final b in list) {
            final s = await one('schedules', b['schedule_id'] as String? ?? '');
            final m = await one('members', b['member_id'] as String? ?? '');
            b.addAll({
              'schedule_date': s?['schedule_date'],
              'start_time': s?['start_time'],
              'end_time': s?['end_time'],
              'facility_name': s?['facility_name'],
              'full_name': m?['full_name'],
            });
          }
          return ok({'bookings': list});
        case 'bookings.create':
          final schedule = await one(
            'schedules',
            payload['schedule_id'] as String? ?? '',
          );
          if (schedule == null) return fail('Jadwal tidak ditemukan');
          final existing = await rows(
            'bookings',
            gymId: payload['gym_id'] as String?,
          );
          final capacity = (schedule['capacity'] as num? ?? 1).toInt();
          final active = existing
              .where(
                (b) =>
                    b['schedule_id'] == payload['schedule_id'] &&
                    b['booking_status'] != 'Cancelled',
              )
              .length;
          if (active >= capacity) return fail('Kapasitas jadwal sudah penuh');
          final memberId =
              payload['member_id'] as String? ??
              (await rows(
                    'members',
                    gymId: payload['gym_id'] as String?,
                  )).firstOrNull?['member_id']
                  as String? ??
              'local-member';
          final booking = make('booking', {
            'gym_id': payload['gym_id'],
            'member_id': memberId,
            'schedule_id': payload['schedule_id'],
            'facility_id': schedule['facility_id'],
            'booking_status': 'Confirmed',
            'booking_time': now,
            'schedule_date': schedule['schedule_date'],
            'start_time': schedule['start_time'],
            'end_time': schedule['end_time'],
            'facility_name': schedule['facility_name'],
          });
          await save('bookings', booking['booking_id'] as String, booking);
          return ok({'booking': booking});
        case 'bookings.cancel':
          final b = await one(
            'bookings',
            payload['booking_id'] as String? ?? '',
          );
          if (b == null) return fail('Booking tidak ditemukan');
          b['booking_status'] = 'Cancelled';
          b['cancelled_at'] = now;
          await save('bookings', b['booking_id'] as String, b);
          return ok({
            'booking_id': b['booking_id'],
            'booking_status': 'Cancelled',
          });
        case 'attendance.list':
          return await listing('attendance', 'attendance');
        case 'attendance.my':
          return ok({'attendance': <dynamic>[]});
        case 'attendance.checkin':
          final attendance = make('attendance', {
            'gym_id': payload['gym_id'],
            'member_id': payload['member_id'],
            'booking_id': payload['booking_id'],
            'check_in_at': now,
            'attendance_method': payload['attendance_method'] ?? 'manual',
          });
          await save(
            'attendance',
            attendance['attendance_id'] as String,
            attendance,
          );
          return ok({'attendance': attendance});
        case 'settings.get':
          final settings = await one(
            'settings',
            payload['gym_id'] as String? ?? '',
          );
          return ok({'settings': settings?['settings'] ?? <String, String>{}});
        case 'settings.update':
          final key = payload['gym_id'] as String;
          final old = await one('settings', key);
          final data = Map<String, dynamic>.from(
            old?['settings'] as Map? ?? {},
          );
          data.addAll(
            Map<String, dynamic>.from(payload['settings'] as Map? ?? {}),
          );
          await save('settings', key, {'settings': data, 'gym_id': key});
          return ok({'settings': data});
        case 'members.update':
        case 'members.deactivate':
          final key = payload['member_id'] as String;
          final item = await one('members', key);
          if (item == null) return fail('Anggota tidak ditemukan');
          if (action.endsWith('deactivate')) {
            item['membership_status'] = 'Inactive';
          } else {
            for (final k in [
              'full_name',
              'email',
              'phone',
              'membership_status',
            ]) {
              if (payload.containsKey(k)) item[k] = payload[k];
            }
          }
          item['updated_at'] = now;
          await save('members', key, item);
          return ok({'member': item});
        case 'facilities.update':
        case 'facilities.deactivate':
          final key = payload['facility_id'] as String;
          final item = await one('facilities', key);
          if (item == null) return fail('Fasilitas tidak ditemukan');
          if (action.endsWith('deactivate')) {
            item['status'] = 'Inactive';
          } else {
            for (final k in [
              'facility_name',
              'description',
              'capacity',
              'status',
            ]) {
              if (payload.containsKey(k)) item[k] = payload[k];
            }
          }
          item['updated_at'] = now;
          await save('facilities', key, item);
          return ok({'facility': item});
        case 'schedules.update':
        case 'schedules.deactivate':
          final key = payload['schedule_id'] as String;
          final item = await one('schedules', key);
          if (item == null) return fail('Jadwal tidak ditemukan');
          if (action.endsWith('deactivate')) {
            item['status'] = 'Inactive';
          } else {
            for (final k in [
              'schedule_date',
              'start_time',
              'end_time',
              'capacity',
              'status',
            ]) {
              if (payload.containsKey(k)) item[k] = payload[k];
            }
          }
          item['updated_at'] = now;
          await save('schedules', key, item);
          return ok({'schedule': item});
        case 'dashboard.stats':
          final gym = payload['gym_id'] as String?;
          final members = await rows('members', gymId: gym);
          final bookings = await rows('bookings', gymId: gym);
          final attendance = await rows('attendance', gymId: gym);
          final today = now.substring(0, 10);
          return ok({
            'stats': {
              'total_members': members.length,
              'active_members': members
                  .where((m) => m['membership_status'] == 'Active')
                  .length,
              'bookings_today': bookings
                  .where((b) => b['schedule_date'] == today)
                  .length,
              'upcoming_bookings': bookings
                  .where(
                    (b) =>
                        b['schedule_date'] != null &&
                        (b['schedule_date'] as String).compareTo(today) >= 0 &&
                        b['booking_status'] != 'Cancelled',
                  )
                  .length,
              'attendance_today': attendance
                  .where(
                    (a) =>
                        (a['check_in_at'] as String? ?? '').startsWith(today),
                  )
                  .length,
              'cancelled_bookings': bookings
                  .where((b) => b['booking_status'] == 'Cancelled')
                  .length,
              'generated_at': now,
            },
          });
        case 'dashboard.charts':
          return ok({
            'charts': {
              'range': payload['range'] ?? '7d',
              'start_date': payload['start_date'] ?? '',
              'end_date': payload['end_date'] ?? '',
              'booking_trend': <dynamic>[],
              'attendance_trend': <dynamic>[],
              'booking_status': <String, int>{},
              'popular_facilities': <dynamic>[],
              'busy_hours': <dynamic>[],
              'generated_at': now,
            },
          });
        case 'integrations.status':
          return ok({
            'connected': false,
            'status': 'Disconnected',
            'local_only': true,
          });
        case 'integrations.disconnect':
          return ok({'connected': false});
        case 'auth.logout':
          return ok({});
        default:
          return fail('Fitur ini tidak tersedia dalam mode lokal: $action');
      }
    } catch (e) {
      return fail('Gagal menyimpan data lokal: $e');
    }
  }
}

final apiClient = ApiClient(ApiConfig.apiUrl.isEmpty ? null : ApiConfig.apiUrl);
