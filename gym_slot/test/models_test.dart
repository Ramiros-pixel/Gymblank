import 'package:flutter_test/flutter_test.dart';
import 'package:gym_slot/core/utils/formatting.dart';
import 'package:gym_slot/models/booking.dart';
import 'package:gym_slot/models/gym.dart';
import 'package:gym_slot/models/schedule.dart';
import 'package:gym_slot/models/user.dart';

void main() {
  group('Kompatibilitas kontrak backend', () {
    test('Gym menerima bentuk Go (name/status/database)', () {
      final gym = Gym.fromJson({
        'gym_id': 'gym_1',
        'owner_user_id': 'usr_1',
        'name': 'Gym Merah',
        'status': 'Active',
        'database': 'gymslot_gym_abc',
        'timezone': 'Asia/Jakarta',
        'created_at': '2026-12-01T10:00:00Z',
        'updated_at': '2026-12-01T10:00:00Z',
        'role': 'owner',
      });
      expect(gym.gymName, 'Gym Merah');
      expect(gym.gymStatus, 'Active');
      expect(gym.spreadsheetId, 'gymslot_gym_abc');
      expect(gym.role, 'owner');
    });

    test('Gym menerima bentuk Apps Script (gym_name/gym_status)', () {
      final gym = Gym.fromJson({
        'gym_id': 'gym_2',
        'gym_name': 'Gym Lama',
        'gym_status': 'Pending',
        'spreadsheet_id': 'sheet-1',
        'owner_user_id': 'usr_2',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });
      expect(gym.gymName, 'Gym Lama');
      expect(gym.gymStatus, 'Pending');
      expect(gym.spreadsheetId, 'sheet-1');
      expect(gym.membershipStatus, 'Active');
    });

    test('User menerima bentuk Go (name/picture) dan Apps Script', () {
      final go = User.fromJson({
        'user_id': 'usr_1',
        'google_sub': 'sub-1',
        'email': 'a@b.c',
        'name': 'Andi',
        'picture': 'https://img',
        'created_at': '2026-12-01T00:00:00Z',
        'updated_at': '2026-12-01T00:00:00Z',
      });
      expect(go.fullName, 'Andi');
      expect(go.photoUrl, 'https://img');
      expect(go.accountStatus, 'Active');

      final apps = User.fromJson({
        'user_id': 'usr_2',
        'google_sub': 'sub-2',
        'email': 'x@y.z',
        'full_name': 'Budi',
        'photo_url': 'https://img2',
        'account_status': 'Suspended',
        'created_at': '',
        'updated_at': '',
      });
      expect(apps.fullName, 'Budi');
      expect(apps.accountStatus, 'Suspended');
    });
  });

  group('Schedule', () {
    test('remaining dari backend Go dipakai untuk sisa kapasitas', () {
      final s = Schedule.fromJson({
        'schedule_id': 'sch_1',
        'facility_id': 'fac_1',
        'schedule_date': '2026-12-03',
        'start_time': '18:00:00',
        'end_time': '19:00:00',
        'capacity': 3,
        'status': 'Active',
        'facility_name': 'Lantai 1',
        'remaining': 0,
      });
      expect(s.facilityName, 'Lantai 1');
      expect(s.remainingOrCapacity, 0);
      expect(s.isFull, isTrue);
      expect(s.isActive, isTrue);
      expect(formatTimeRange(s.startTime, s.endTime), '18:00 - 19:00');
    });

    test('tanpa remaining (Apps Script) dianggap masih tersedia', () {
      final s = Schedule.fromJson({
        'schedule_id': 'sch_2',
        'facility_id': 'fac_2',
        'schedule_date': '2026-12-03',
        'start_time': '07:00:00',
        'end_time': '08:00:00',
        'capacity': 2,
      });
      expect(s.remainingOrCapacity, 2);
      expect(s.isFull, isFalse);
    });
  });

  group('Booking', () {
    test('menerima baris JOIN (facility_name, schedule_date, jam)', () {
      final b = Booking.fromJson({
        'booking_id': 'bkg_1',
        'member_id': 'mbr_1',
        'schedule_id': 'sch_1',
        'facility_id': 'fac_1',
        'booking_status': 'Confirmed',
        'schedule_date': '2099-01-01',
        'start_time': '18:00:00',
        'end_time': '19:00:00',
        'facility_name': 'Lantai 1',
        'created_at': '2026-12-02T00:00:00Z',
      });
      expect(b.facilityName, 'Lantai 1');
      expect(b.isActive, isTrue);
      expect(b.isPast, isFalse);
      expect(b.canCancel, isTrue);

      final cancelled = b.copyWith(bookingStatus: 'Cancelled');
      expect(cancelled.isActive, isFalse);
      expect(cancelled.canCancel, isFalse);
      expect(cancelled.facilityName, 'Lantai 1');
    });

    test('booking kedaluwarsa tidak bisa dibatalkan', () {
      final b = Booking.fromJson({
        'booking_id': 'bkg_2',
        'member_id': 'mbr_1',
        'schedule_id': 'sch_0',
        'schedule_date': '2020-01-01',
        'start_time': '07:00:00',
        'end_time': '08:00:00',
        'booking_status': 'Confirmed',
      });
      expect(b.isPast, isTrue);
      expect(b.canCancel, isFalse);
    });
  });

  group('Formatting', () {
    test('isoDate & formatLongDate & formatTimeHm', () {
      final d = DateTime(2026, 12, 2, 11, 36);
      expect(isoDate(d), '2026-12-02');
      expect(formatLongDate(d), 'Rabu, 2 Desember 2026');
      expect(formatDayMonth(d), '2 Des');
      expect(formatTimeHm('18:05:00'), '18:05');
      expect(formatTimeHm('2026-12-02T11:36:00Z'), '11:36');
      expect(combineDateTime('2026-12-02', '18:00:00'), DateTime(2026, 12, 2, 18));
      expect(parseDateOnly('2026-12-02T04:36:00Z'), DateTime(2026, 12, 2));
    });
  });
}