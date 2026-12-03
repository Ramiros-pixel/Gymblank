class Attendance {
  final String attendanceId;
  final String memberId;
  final String? bookingId;
  final String? checkInAt;
  final String? attendanceMethod;
  final String? deviceId;
  final String? createdBy;
  final String? createdAt;
  final String? facilityName;
  final String? scheduleDate;
  final String? startTime;
  final String? endTime;

  Attendance({
    required this.attendanceId,
    required this.memberId,
    this.bookingId,
    this.checkInAt,
    this.attendanceMethod,
    this.deviceId,
    this.createdBy,
    this.createdAt,
    this.facilityName,
    this.scheduleDate,
    this.startTime,
    this.endTime,
  });

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      attendanceId: json['attendance_id'] as String,
      memberId: json['member_id'] as String? ?? '',
      bookingId: json['booking_id'] as String?,
      checkInAt: json['check_in_at'] as String?,
      attendanceMethod: json['attendance_method'] as String?,
      deviceId: json['device_id'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      facilityName: json['facility_name'] as String?,
      scheduleDate: json['schedule_date'] as String?,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
    );
  }
}
