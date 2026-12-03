import 'package:flutter/material.dart';
import 'package:gym_slot/core/theme/app_colors.dart';
import 'package:gym_slot/core/theme/app_spacing.dart';
import 'package:gym_slot/core/utils/formatting.dart';
import 'package:gym_slot/models/booking.dart';
import 'package:gym_slot/models/attendance.dart';
import 'package:gym_slot/models/gym.dart';
import 'package:gym_slot/providers/booking_provider.dart';
import 'package:gym_slot/shared/widgets/app_button.dart';
import 'package:gym_slot/shared/widgets/app_card.dart';
import 'package:gym_slot/shared/widgets/app_states.dart';
import 'package:gym_slot/shared/widgets/status_chip.dart';
import 'package:provider/provider.dart';

/// Booking milik member (desain.md 8.6): mendatang & riwayat, dengan
/// pembatalan (hanya booking yang masih aktif dan belum lewat).
class MyBookingsScreen extends StatefulWidget {
  final Gym gym;

  const MyBookingsScreen({super.key, required this.gym});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String? _busyBookingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final provider = context.read<BookingProvider>();
    await Future.wait([
      provider.loadMyBookings(widget.gym.gymId),
      provider.loadMyAttendance(widget.gym.gymId),
    ]);
  }

  Future<void> _cancel(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan booking?'),
        content: Text(
          '${booking.facilityName ?? 'Slot'} '
          '${formatTimeRange(booking.startTime, booking.endTime)} akan dibatalkan. '
          'Slot ini bisa diambil anggota lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<BookingProvider>();
    setState(() => _busyBookingId = booking.bookingId);
    final ok = await provider.cancelBooking(
      gymId: widget.gym.gymId,
      bookingId: booking.bookingId,
    );
    if (!mounted) return;
    setState(() => _busyBookingId = null);

    if (ok) {
      showSuccessSnack(context, 'Booking dibatalkan');
    } else {
      showErrorSnack(
        context,
        provider.lastError ?? 'Gagal membatalkan booking',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();
    final upcoming = provider.upcomingBookings;
    final past = provider.pastBookings;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'BOOKING SAYA',
          style: TextStyle(
            fontFamily: 'BarlowCondensed',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.red,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            if (provider.bookingsLoading && provider.bookings.isEmpty)
              ...List.generate(
                2,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.sm),
                  child: SkeletonBox(height: 96),
                ),
              )
            else if (provider.lastError != null && provider.bookings.isEmpty)
              ErrorState(message: provider.lastError!, onRetry: _load)
            else if (provider.bookings.isEmpty)
              EmptyState(
                icon: Icons.event_available,
                title: 'Belum ada booking',
                message: 'Booking slot pertamamu dari tab Jadwal.',
              )
            else ...[
              _sectionTitle('MENDATANG'),
              if (upcoming.isEmpty)
                AppCard(
                  child: Text(
                    'Tidak ada booking aktif.',
                    style: TextStyle(fontSize: 14, color: AppColors.gray500),
                  ),
                )
              else
                ...upcoming.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _BookingCard(
                      booking: b,
                      busy: _busyBookingId == b.bookingId,
                      onCancel: () => _cancel(b),
                    ),
                  ),
                ),
              if (past.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _sectionTitle('RIWAYAT'),
                ...past.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _BookingCard(booking: b, busy: false),
                  ),
                ),
              ],
            ],
            if (provider.attendance.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _sectionTitle('CHECK-IN SAYA'),
              ...provider.attendance.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _AttendanceCard(attendance: item),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'BarlowCondensed',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.black,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  final Attendance attendance;
  const _AttendanceCard({required this.attendance});

  @override
  Widget build(BuildContext context) {
    final date = parseDateOnly(attendance.scheduleDate ?? attendance.checkInAt);
    final checkIn = DateTime.tryParse(attendance.checkInAt ?? '')?.toLocal();
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.verified, color: AppColors.red),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attendance.facilityName?.isNotEmpty == true
                      ? attendance.facilityName!
                      : 'Check-in berhasil',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (date != null) Text(formatLongDate(date)),
                if (attendance.startTime?.isNotEmpty == true)
                  Text(
                    formatTimeRange(attendance.startTime, attendance.endTime),
                  ),
                if (checkIn != null)
                  Text(
                    'Masuk ${TimeOfDay.fromDateTime(checkIn).format(context)}',
                    style: TextStyle(color: AppColors.gray500, fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  final bool busy;
  final VoidCallback? onCancel;

  const _BookingCard({
    required this.booking,
    required this.busy,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final date = parseDateOnly(booking.scheduleDate);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.facilityName ?? 'Fasilitas',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date == null
                          ? (booking.scheduleDate ?? '-')
                          : formatLongDate(date),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.gray500,
                      ),
                    ),
                    Text(
                      formatTimeRange(booking.startTime, booking.endTime),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.gray500,
                      ),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: booking.isPast && booking.isActive
                    ? 'Selesai'
                    : (booking.bookingStatus ?? '-'),
                style: booking.isPast && booking.isActive
                    ? StatusChipStyle.completed
                    : StatusChip.styleFor(booking.bookingStatus),
              ),
            ],
          ),
          if (booking.canCancel && onCancel != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Batalkan',
              variant: AppButtonVariant.danger,
              loading: busy,
              onPressed: onCancel,
            ),
          ],
        ],
      ),
    );
  }
}
