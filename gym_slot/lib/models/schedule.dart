/// Satu slot jadwal gym.
/// Backend Go mengembalikan `facility_name` dan `remaining` (sisa kapasitas)
/// dari JOIN; Apps Script tidak — jadi keduanya opsional.
class Schedule {
  final String scheduleId;
  final String facilityId;
  final String? gymId;
  final String scheduleDate;
  final String startTime;
  final String endTime;
  final int capacity;
  final String? status;
  final String? createdAt;
  final String? updatedAt;
  final String? facilityName;
  final int? remaining;

  Schedule({
    required this.scheduleId,
    required this.facilityId,
    this.gymId,
    required this.scheduleDate,
    required this.startTime,
    required this.endTime,
    this.capacity = 1,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.facilityName,
    this.remaining,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) {
    return Schedule(
      scheduleId: json['schedule_id'] as String? ?? '',
      facilityId: json['facility_id'] as String? ?? '',
      gymId: json['gym_id'] as String?,
      scheduleDate: json['schedule_date'] as String? ?? '',
      startTime: json['start_time'] as String? ?? '',
      endTime: json['end_time'] as String? ?? '',
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      status: json['status'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      facilityName: json['facility_name'] as String?,
      remaining: (json['remaining'] as num?)?.toInt(),
    );
  }

  Schedule copyWith({String? status}) {
    return Schedule(
      scheduleId: scheduleId,
      facilityId: facilityId,
      gymId: gymId,
      scheduleDate: scheduleDate,
      startTime: startTime,
      endTime: endTime,
      capacity: capacity,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      facilityName: facilityName,
      remaining: remaining,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schedule_id': scheduleId,
      'facility_id': facilityId,
      'gym_id': gymId,
      'schedule_date': scheduleDate,
      'start_time': startTime,
      'end_time': endTime,
      'capacity': capacity,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'facility_name': facilityName,
      'remaining': remaining,
    };
  }

  bool get isActive => status == null || status == 'Active';

  /// Sisa slot; kalau backend tidak mengirim `remaining`, anggap masih ada
  /// (validasi sebenarnya tetap di server saat booking dibuat).
  int get remainingOrCapacity => remaining ?? capacity;

  bool get isFull => remainingOrCapacity <= 0;
}
