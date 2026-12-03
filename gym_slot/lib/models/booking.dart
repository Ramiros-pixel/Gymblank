import 'package:gym_slot/core/utils/formatting.dart';

/// Booking milik anggota.
/// Backend (Go dan Apps Script) mengembalikan baris booking apa adanya;
/// `bookings.list` / `bookings.my` menambahkan kolom hasil JOIN jadwal +
/// fasilitas, jadi model ini menerima keduanya (longgar terhadap null).
class Booking {
  final String bookingId;
  final String memberId;
  final String scheduleId;
  final String? facilityId;
  final String? bookingStatus;
  final String? bookingTime;
  final String? cancelledAt;
  final String? createdAt;
  final String? updatedAt;

  // Hasil JOIN (opsional): dipakai untuk menampilkan kartu booking.
  final String? memberName;
  final String? scheduleDate;
  final String? startTime;
  final String? endTime;
  final String? facilityName;

  Booking({
    required this.bookingId,
    required this.memberId,
    required this.scheduleId,
    this.facilityId,
    this.bookingStatus,
    this.bookingTime,
    this.cancelledAt,
    this.createdAt,
    this.updatedAt,
    this.memberName,
    this.scheduleDate,
    this.startTime,
    this.endTime,
    this.facilityName,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      bookingId: json['booking_id'] as String? ?? '',
      memberId: json['member_id'] as String? ?? '',
      scheduleId: json['schedule_id'] as String? ?? '',
      facilityId: json['facility_id'] as String?,
      bookingStatus: json['booking_status'] as String?,
      bookingTime: json['booking_time'] as String?,
      cancelledAt: json['cancelled_at'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      memberName: json['full_name'] as String?,
      scheduleDate: json['schedule_date'] as String?,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      facilityName: json['facility_name'] as String?,
    );
  }

  /// Booking aktif = masih dihitung sebagai pemakaian kapasitas.
  bool get isActive =>
      bookingStatus == 'Pending' || bookingStatus == 'Confirmed';

  /// Sudah lewat waktunya (akhir jadwal < sekarang).
  bool get isPast {
    final end = combineDateTime(scheduleDate, endTime);
    if (end == null) return false;
    return end.isBefore(DateTime.now());
  }

  /// Bisa dibatalkan member: masih aktif dan belum lewat.
  bool get canCancel => isActive && !isPast;

  Booking copyWith({String? bookingStatus, String? cancelledAt}) {
    return Booking(
      bookingId: bookingId,
      memberId: memberId,
      scheduleId: scheduleId,
      facilityId: facilityId,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      bookingTime: bookingTime,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      memberName: memberName,
      scheduleDate: scheduleDate,
      startTime: startTime,
      endTime: endTime,
      facilityName: facilityName,
    );
  }
}
