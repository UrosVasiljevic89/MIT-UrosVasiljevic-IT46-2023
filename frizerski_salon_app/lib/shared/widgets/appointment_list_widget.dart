import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/settings_providers.dart';

class AppointmentListWidget extends ConsumerWidget {
  final List<Appointment> appointments;
  final void Function(Appointment)? onTap;

  const AppointmentListWidget({
    super.key,
    required this.appointments,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (appointments.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_busy, color: AppColors.mutedForeground, size: 40),
              SizedBox(height: 12),
              Text('No appointments',
                  style: TextStyle(color: AppColors.mutedForeground)),
            ],
          ),
        ),
      );
    }
    final currency =
        ref.watch(bookingSettingsProvider).valueOrNull?.defaultCurrency;
    return Column(
      children: appointments
          .map((a) => _AppointmentTile(
                appointment: a,
                currency: currency,
                onTap: onTap != null ? () => onTap!(a) : null,
              ))
          .toList(),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  final Appointment appointment;
  final String? currency;
  final VoidCallback? onTap;

  const _AppointmentTile(
      {required this.appointment, required this.currency, this.onTap});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return AppColors.success;
      case 'cancelled':
        return AppColors.destructive;
      case 'no_show':
      case 'no-show':
        return AppColors.warning;
      default:
        return AppColors.sidebarPrimary;
    }
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('HH:mm').format(dt);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final staffColor = appointment.staff?.color;
    Color accentColor = AppColors.sidebarPrimary;
    if (staffColor != null) {
      try {
        accentColor = Color(
            int.parse(staffColor.replaceAll('#', '0xFF')));
      } catch (_) {}
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 48,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          appointment.client?.fullName ?? 'Unknown Client',
                          style: const TextStyle(
                            color: AppColors.foreground,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _statusColor(appointment.status)
                              .withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          appointment.status.toUpperCase(),
                          style: TextStyle(
                            color: _statusColor(appointment.status),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 12, color: AppColors.mutedForeground),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatTime(appointment.startTime)} - ${_formatTime(appointment.endTime)}',
                        style: const TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                      ),
                      if (appointment.staff != null) ...[
                        const SizedBox(width: 12),
                        const Icon(Icons.person_outline,
                            size: 12, color: AppColors.mutedForeground),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            appointment.staff!.displayName ??
                                appointment.staff!.name,
                            style: const TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (appointment.services != null &&
                      appointment.services!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        appointment.services!.map((s) => s.serviceName).join(', '),
                        style: const TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            if (appointment.totalPrice != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  formatPrice(currency, appointment.totalPrice!),
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
