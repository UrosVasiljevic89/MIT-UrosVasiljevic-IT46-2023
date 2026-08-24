import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/settings_providers.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/appointment_list_widget.dart';
import '../../shared/widgets/quick_actions_widget.dart';

final dashboardProvider = FutureProvider<DashboardSummary>((ref) async {
  final data = await apiClient.getDashboardSummary();
  return DashboardSummary.fromJson(data);
});

final staffListProvider = FutureProvider<List<Staff>>((ref) async {
  final data = await apiClient.getStaff();
  return data.map((e) => Staff.fromJson(e as Map<String, dynamic>)).toList();
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardProvider);
    final staffAsync = ref.watch(staffListProvider);
    final isWide = MediaQuery.of(context).size.width >= 1024;

    return AppScaffold(
      title: 'Dashboard',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: AppColors.mutedForeground),
          onPressed: () {
            ref.invalidate(dashboardProvider);
            ref.invalidate(staffListProvider);
          },
        ),
      ],
      child: summaryAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.sidebarPrimary),
        ),
        error: (e, _) => _ErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (summary) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Row(
                children: [
                  const Icon(
                    Icons.today_outlined,
                    color: AppColors.mutedForeground,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('EEEE, MMMM d, y').format(DateTime.now()),
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _buildKpiGrid(context, summary, isWide),
              const SizedBox(height: 24),

              _RevenueCard(
                revenue: summary.revenue,
                currency: ref
                    .watch(bookingSettingsProvider)
                    .valueOrNull
                    ?.defaultCurrency,
              ),
              const SizedBox(height: 24),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _UpcomingAppointmentsCard(
                        appointments: summary.upcomingAppointments,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          staffAsync.when(
                            loading: () => const SizedBox.shrink(),
                            error: (_, __) => const SizedBox.shrink(),
                            data: (staff) => _TeamStatusCard(staff: staff),
                          ),
                          const SizedBox(height: 20),
                          const QuickActionsWidget(),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    _UpcomingAppointmentsCard(
                      appointments: summary.upcomingAppointments,
                    ),
                    const SizedBox(height: 20),
                    staffAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (staff) => _TeamStatusCard(staff: staff),
                    ),
                    const SizedBox(height: 20),
                    const QuickActionsWidget(),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    DashboardSummary summary,
    bool isWide,
  ) {
    final cards = [
      KpiCard(
        title: "Today's Appointments",
        value: summary.todayAppointments.toString(),
        subtitle: 'Scheduled for today',
        icon: Icons.calendar_today_outlined,
        iconColor: AppColors.chart1,
      ),
      KpiCard(
        title: 'This Week',
        value: summary.weekAppointments.toString(),
        subtitle: 'Total appointments',
        icon: Icons.date_range_outlined,
        iconColor: AppColors.chart4,
      ),
      KpiCard(
        title: 'No-Shows',
        value: summary.noShows.toString(),
        subtitle: 'This month',
        icon: Icons.event_busy_outlined,
        iconColor: AppColors.destructive,
        valueColor: summary.noShows > 0 ? AppColors.destructive : null,
      ),
      KpiCard(
        title: 'New Clients',
        value: summary.newClients.toString(),
        subtitle: 'This month',
        icon: Icons.person_add_outlined,
        iconColor: AppColors.chart2,
      ),
    ];

    if (isWide) {
      return Row(
        children: cards
            .map(
              (c) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: c,
                ),
              ),
            )
            .toList(),
      );
    }
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.0,
      children: cards,
    );
  }
}

class _RevenueCard extends StatelessWidget {
  final Map<String, double> revenue;
  final String? currency;
  const _RevenueCard({required this.revenue, required this.currency});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.chart2.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.attach_money,
                  color: AppColors.chart2,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Revenue',
                style: TextStyle(
                  color: AppColors.foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _RevenueStat(
                  label: 'Today',
                  value: formatPriceCompact(currency, revenue['today'] ?? 0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RevenueStat(
                  label: 'This Week',
                  value: formatPriceCompact(currency, revenue['week'] ?? 0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RevenueStat(
                  label: 'This Month',
                  value: formatPriceCompact(currency, revenue['month'] ?? 0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RevenueStat extends StatelessWidget {
  final String label;
  final String value;
  const _RevenueStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.mutedForeground,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: const TextStyle(
              color: AppColors.foreground,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _UpcomingAppointmentsCard extends StatelessWidget {
  final List<Appointment> appointments;
  const _UpcomingAppointmentsCard({required this.appointments});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_note_outlined,
                color: AppColors.sidebarPrimary,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'Upcoming Appointments',
                style: TextStyle(
                  color: AppColors.foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${appointments.length}',
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppointmentListWidget(appointments: appointments.take(8).toList()),
        ],
      ),
    );
  }
}

class _TeamStatusCard extends StatelessWidget {
  final List<Staff> staff;
  const _TeamStatusCard({required this.staff});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.group_outlined,
                color: AppColors.sidebarPrimary,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Team Status',
                style: TextStyle(
                  color: AppColors.foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (staff.isEmpty)
            const Text(
              'No staff members',
              style: TextStyle(color: AppColors.mutedForeground),
            )
          else
            ...staff.take(6).map((s) => _StaffTile(staff: s)),
        ],
      ),
    );
  }
}

class _StaffTile extends StatelessWidget {
  final Staff staff;
  const _StaffTile({required this.staff});

  @override
  Widget build(BuildContext context) {
    Color avatarColor = AppColors.sidebarPrimary;
    if (staff.color != null) {
      try {
        avatarColor = Color(int.parse(staff.color!.replaceAll('#', '0xFF')));
      } catch (_) {}
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: avatarColor.withOpacity(0.2),
            child: Text(
              (staff.displayName ?? staff.name)[0].toUpperCase(),
              style: TextStyle(
                color: avatarColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  staff.displayName ?? staff.name,
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  staff.role,
                  style: const TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Active',
              style: TextStyle(
                color: AppColors.success,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.destructive,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load dashboard',
              style: const TextStyle(
                color: AppColors.foreground,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.mutedForeground,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
