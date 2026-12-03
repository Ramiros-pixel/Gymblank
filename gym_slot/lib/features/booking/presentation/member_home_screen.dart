import 'package:flutter/material.dart';
import 'package:gym_slot/core/theme/app_colors.dart';
import 'package:gym_slot/core/theme/app_spacing.dart';
import 'package:gym_slot/core/utils/formatting.dart';
import 'package:gym_slot/features/booking/presentation/member_schedule_screen.dart';
import 'package:gym_slot/features/booking/presentation/my_bookings_screen.dart';
import 'package:gym_slot/models/booking.dart';
import 'package:gym_slot/models/gym.dart';
import 'package:gym_slot/providers/auth_provider.dart';
import 'package:gym_slot/providers/booking_provider.dart';
import 'package:gym_slot/shared/widgets/app_card.dart';
import 'package:gym_slot/shared/widgets/app_states.dart';
import 'package:gym_slot/shared/widgets/status_chip.dart';
import 'package:provider/provider.dart';

/// Beranda member (desain.md 7.1 & 8.6): booking berikutnya + jalan cepat
/// ke jadwal dan riwayat booking.
class MemberHomeScreen extends StatefulWidget {
  final Gym gym;

  const MemberHomeScreen({super.key, required this.gym});

  @override
  State<MemberHomeScreen> createState() => _MemberHomeScreenState();
}

class _MemberHomeScreenState extends State<MemberHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() =>
      context.read<BookingProvider>().loadMyBookings(widget.gym.gymId);

  void _openSchedule() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MemberScheduleScreen(gym: widget.gym),
      ),
    );
  }

  void _openBookings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyBookingsScreen(gym: widget.gym),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<BookingProvider>();
    final upcoming = provider.upcomingBookings;
    final next = upcoming.isEmpty ? null : upcoming.first;
    final name = user?.fullName.isNotEmpty == true ? user!.fullName : 'Anggota';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.gym.gymName.toUpperCase(),
          style: const TextStyle(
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
            Text(
              'Halo, $name.',
              style: const TextStyle(
                fontFamily: 'BarlowCondensed',
                fontSize: 28,
                height: 32 / 28,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Siap latihan hari ini?',
              style: TextStyle(fontSize: 14, color: AppColors.gray500),
            ),
            const SizedBox(height: AppSpacing.lg),
            _NextBookingCard(
              booking: next,
              loading: provider.bookingsLoading && provider.bookings.isEmpty,
              onOpenSchedule: _openSchedule,
              onOpenBookings: _openBookings,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.calendar_month_outlined,
                    label: 'Lihat jadwal',
                    onTap: _openSchedule,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.event_available_outlined,
                    label: 'Booking saya',
                    onTap: _openBookings,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cara booking',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _step('1', 'Pilih tanggal di tab Jadwal.'),
                  _step('2', 'Pilih slot yang masih ada sisa kapasitas.'),
                  _step('3', 'Konfirmasi — booking langsung berstatus Confirmed.'),
                  _step('4', 'Tunjukkan booking saat check-in di gym.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.black,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: AppColors.gray700),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextBookingCard extends StatelessWidget {
  final Booking? booking;
  final bool loading;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenBookings;

  const _NextBookingCard({
    required this.booking,
    required this.loading,
    required this.onOpenSchedule,
    required this.onOpenBookings,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SkeletonBox(height: 148, radius: BorderRadius.all(Radius.circular(16)));
    }

    if (booking == null) {
      return HeroCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'BELUM ADA BOOKING',
              style: TextStyle(
                fontFamily: 'BarlowCondensed',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Ambil slot pertamamu sekarang.',
              style: TextStyle(fontSize: 14, color: AppColors.gray500),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onOpenSchedule,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusButton),
                  ),
                ),
                child: const Text('Cari jadwal'),
              ),
            ),
          ],
        ),
      );
    }

    final date = parseDateOnly(booking!.scheduleDate);

    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BOOKING BERIKUTNYA',
            style: TextStyle(
              fontFamily: 'BarlowCondensed',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.redBright,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            booking!.facilityName ?? 'Fasilitas',
            style: const TextStyle(
              fontFamily: 'BarlowCondensed',
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            date == null ? (booking!.scheduleDate ?? '-') : formatLongDate(date),
            style: const TextStyle(fontSize: 14, color: AppColors.gray500),
          ),
          Text(
            formatTimeRange(booking!.startTime, booking!.endTime),
            style: const TextStyle(fontSize: 14, color: AppColors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              StatusChip(
                label: booking!.bookingStatus ?? 'Confirmed',
                style: StatusChip.styleFor(booking!.bookingStatus),
              ),
              const Spacer(),
              TextButton(
                onPressed: onOpenBookings,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.white,
                ),
                child: const Text('Kelola'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: AppColors.red),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }
}