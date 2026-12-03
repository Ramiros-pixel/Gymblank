import 'package:flutter/material.dart';
import 'package:gym_slot/core/theme/app_colors.dart';
import 'package:gym_slot/core/theme/app_spacing.dart';
import 'package:gym_slot/core/utils/formatting.dart';
import 'package:gym_slot/models/booking.dart';
import 'package:gym_slot/models/gym.dart';
import 'package:gym_slot/models/schedule.dart';
import 'package:gym_slot/providers/booking_provider.dart';
import 'package:gym_slot/shared/widgets/app_button.dart';
import 'package:gym_slot/shared/widgets/app_card.dart';
import 'package:gym_slot/shared/widgets/app_states.dart';
import 'package:gym_slot/shared/widgets/status_chip.dart';
import 'package:provider/provider.dart';

/// Layar Jadwal untuk member (desain.md 8.6a): pilih tanggal, lihat sisa
/// kapasitas per slot, lalu booking dengan konfirmasi di bottom sheet.
class MemberScheduleScreen extends StatefulWidget {
  final Gym gym;

  const MemberScheduleScreen({super.key, required this.gym});

  @override
  State<MemberScheduleScreen> createState() => _MemberScheduleScreenState();
}

class _MemberScheduleScreenState extends State<MemberScheduleScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _busyScheduleId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final provider = context.read<BookingProvider>();
    await Future.wait([
      provider.loadSchedules(widget.gym.gymId, date: isoDate(_selectedDate)),
      provider.loadMyBookings(widget.gym.gymId),
    ]);
  }

  void _selectDate(DateTime date) {
    setState(() => _selectedDate = DateTime(date.year, date.month, date.day));
    _load();
  }

  Future<void> _confirmBooking(Schedule schedule) async {
    final provider = context.read<BookingProvider>();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusBottomSheet)),
      ),
      builder: (_) => _ConfirmBookingSheet(schedule: schedule),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyScheduleId = schedule.scheduleId);
    final booking = await provider.createBooking(
      gymId: widget.gym.gymId,
      scheduleId: schedule.scheduleId,
    );
    if (!mounted) return;
    setState(() => _busyScheduleId = null);

    if (booking != null) {
      showSuccessSnack(
        context,
        'Booking ${schedule.facilityName ?? 'slot'} ${formatTimeRange(schedule.startTime, schedule.endTime)} berhasil',
      );
      await _load();
    } else {
      showErrorSnack(context, provider.lastError ?? 'Booking gagal');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();
    final schedules = provider.schedules;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'JADWAL',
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
            _DateStrip(
              selected: _selectedDate,
              onSelected: _selectDate,
            ),
            const SizedBox(height: AppSpacing.md),
            if (provider.schedulesLoading)
              ...List.generate(
                3,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.sm),
                  child: SkeletonBox(height: 96),
                ),
              )
            else if (provider.lastError != null && schedules.isEmpty)
              ErrorState(message: provider.lastError!, onRetry: _load)
            else if (schedules.isEmpty)
              EmptyState(
                icon: Icons.event_busy,
                title: 'Belum ada jadwal',
                message:
                    'Belum ada slot pada ${formatDayMonth(_selectedDate)}. Coba tanggal lain.',
              )
            else
              ...schedules.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _ScheduleCard(
                    schedule: s,
                    activeBooking:
                        provider.activeBookingForSchedule(s.scheduleId),
                    busy: _busyScheduleId == s.scheduleId,
                    onBook: () => _confirmBooking(s),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pemilih 14 hari ke depan (desain.md 8.6a: tanggal, bukan tanggal manual).
class _DateStrip extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  const _DateStrip({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(
      14,
      (i) => DateTime(today.year, today.month, today.day).add(Duration(days: i)),
    );

    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (_, i) {
          final day = days[i];
          final isSelected = day.year == selected.year &&
              day.month == selected.month &&
              day.day == selected.day;
          return InkWell(
            onTap: () => onSelected(day),
            borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
            child: Container(
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.black : AppColors.white,
                borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
                border: Border.all(
                  color: isSelected ? AppColors.black : AppColors.gray200,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekdayShort(day),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? AppColors.white : AppColors.gray500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontFamily: 'BarlowCondensed',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppColors.white : AppColors.black,
                    ),
                  ),
                  Text(
                    formatDayMonth(day).split(' ').last,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? AppColors.white : AppColors.gray500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final Booking? activeBooking;
  final bool busy;
  final VoidCallback onBook;

  const _ScheduleCard({
    required this.schedule,
    required this.activeBooking,
    required this.busy,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final booked = activeBooking != null;
    final full = schedule.isFull;
    final remaining = schedule.remainingOrCapacity;

    final String actionLabel;
    if (booked) {
      actionLabel = 'TERBOOKING';
    } else if (full) {
      actionLabel = 'PENUH';
    } else {
      actionLabel = 'BOOKING';
    }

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
                      schedule.facilityName ?? 'Fasilitas',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatTimeRange(schedule.startTime, schedule.endTime),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.gray500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        if (booked) ...[
                          const StatusChip(
                            label: 'Sudah dibooking',
                            style: StatusChipStyle.confirmed,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ] else if (full)
                          const StatusChip(
                            label: 'Penuh',
                            style: StatusChipStyle.rejected,
                          )
                        else
                          StatusChip(
                            label: 'Sisa $remaining dari ${schedule.capacity}',
                            style: StatusChipStyle.active,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 128,
                child: AppButton(
                  label: actionLabel,
                  variant: AppButtonVariant.primary,
                  loading: busy,
                  onPressed: booked || full ? null : onBook,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Konfirmasi booking (desain.md 6.6): ringkasan slot, satu aksi utama.
class _ConfirmBookingSheet extends StatelessWidget {
  final Schedule schedule;

  const _ConfirmBookingSheet({required this.schedule});

  @override
  Widget build(BuildContext context) {
    final date = parseDateOnly(schedule.scheduleDate);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.gray200,
                borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
              ),
            ),
            Text(
              'KONFIRMASI BOOKING',
              style: const TextStyle(
                fontFamily: 'BarlowCondensed',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _row('Fasilitas', schedule.facilityName ?? '-'),
            _row(
              'Tanggal',
              date == null ? schedule.scheduleDate : formatLongDate(date),
            ),
            _row(
              'Jam',
              formatTimeRange(schedule.startTime, schedule.endTime),
            ),
            _row(
              'Sisa kapasitas',
              '${schedule.remainingOrCapacity} dari ${schedule.capacity}',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Konfirmasi booking',
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: 'Batal',
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: AppColors.gray500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}