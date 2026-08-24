import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_scaffold.dart';

final _overviewProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return apiClient.getAnalyticsOverview();
});

final _revenueProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return apiClient.getAnalyticsRevenue();
});

final _servicesProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return apiClient.getAnalyticsServices();
});

final _staffPerfProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return apiClient.getAnalyticsStaffPerformance();
});

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(_overviewProvider);
    ref.invalidate(_revenueProvider);
    ref.invalidate(_servicesProvider);
    ref.invalidate(_staffPerfProvider);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Analytics',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: AppColors.mutedForeground),
          onPressed: _refresh,
          tooltip: 'Refresh',
        ),
      ],
      child: Column(
        children: [
          Container(
            color: AppColors.sidebar,
            child: TabBar(
              controller: _tab,
              isScrollable: true,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Revenue'),
                Tab(text: 'Services'),
                Tab(text: 'Staff'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [
                _OverviewTab(),
                _RevenueTab(),
                _ServicesTab(),
                _StaffTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_overviewProvider);
    return async.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => _ErrorRetry(error: e.toString(), onRetry: () => ref.invalidate(_overviewProvider)),
      data: (data) {
        final noShowRate = (data['noShowRate'] as num?)?.toDouble() ?? 0;
        final clientRetention = (data['clientRetention'] as num?)?.toDouble() ?? 0;
        final revenueByMonth = (data['revenueByMonth'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        final occupancyByDay = (data['occupancyByDay'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        final topServices = (data['topServices'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _KpiCard(
                      title: 'No-Show Rate',
                      value: '${noShowRate.toStringAsFixed(1)}%',
                      icon: Icons.event_busy_outlined,
                      color: noShowRate > 10 ? AppColors.destructive : AppColors.chart2,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _KpiCard(
                      title: 'Client Retention',
                      value: '${clientRetention.toStringAsFixed(1)}%',
                      icon: Icons.people_outline,
                      color: clientRetention > 70 ? AppColors.chart2 : AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _RevenueLineChart(data: revenueByMonth),
              const SizedBox(height: 20),
              LayoutBuilder(builder: (ctx, box) {
                if (box.maxWidth >= 700) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _OccupancyBarChart(data: occupancyByDay)),
                      const SizedBox(width: 20),
                      Expanded(child: _TopServicesPie(data: topServices)),
                    ],
                  );
                }
                return Column(children: [
                  _OccupancyBarChart(data: occupancyByDay),
                  const SizedBox(height: 20),
                  _TopServicesPie(data: topServices),
                ]);
              }),
            ],
          ),
        );
      },
    );
  }
}

class _RevenueTab extends ConsumerWidget {
  const _RevenueTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_revenueProvider);
    return async.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => _ErrorRetry(error: e.toString(), onRetry: () => ref.invalidate(_revenueProvider)),
      data: (data) {
        final total = (data['totalRevenue'] as num?)?.toDouble() ?? 0;
        final today = (data['todayRevenue'] as num?)?.toDouble() ?? 0;
        final week = (data['weekRevenue'] as num?)?.toDouble() ?? 0;
        final month = (data['monthRevenue'] as num?)?.toDouble() ?? 0;
        final daily = (data['dailyRevenue'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        final byService = (data['revenueByService'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [

              LayoutBuilder(builder: (ctx, box) {
                final kpis = [
                  ('Today', today),
                  ('This Week', week),
                  ('This Month', month),
                  ('All Time', total),
                ];
                if (box.maxWidth >= 700) {
                  return Row(
                    children: kpis
                        .map((e) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: _RevenueKpiCard(label: e.$1, value: e.$2),
                              ),
                            ))
                        .toList(),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: kpis
                      .map((e) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _RevenueKpiCard(label: e.$1, value: e.$2),
                          ))
                      .toList(),
                );
              }),
              const SizedBox(height: 20),
              _DailyRevenueChart(data: daily),
              const SizedBox(height: 20),
              _RevenueByServiceList(data: byService),
            ],
          ),
        );
      },
    );
  }
}

class _ServicesTab extends ConsumerWidget {
  const _ServicesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_servicesProvider);
    return async.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => _ErrorRetry(error: e.toString(), onRetry: () => ref.invalidate(_servicesProvider)),
      data: (data) {
        final services =
            (data['services'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        final totalBookings = (data['totalBookings'] as num?)?.toInt() ?? 0;
        final avgDuration = (data['averageDurationMinutes'] as num?)?.toInt() ?? 0;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _KpiCard(
                      title: 'Total Bookings',
                      value: '$totalBookings',
                      icon: Icons.calendar_today_outlined,
                      color: AppColors.chart1,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _KpiCard(
                      title: 'Avg Duration',
                      value: '${avgDuration}min',
                      icon: Icons.timer_outlined,
                      color: AppColors.chart3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _ServicesTable(services: services),
            ],
          ),
        );
      },
    );
  }
}

class _StaffTab extends ConsumerWidget {
  const _StaffTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_staffPerfProvider);
    return async.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => _ErrorRetry(error: e.toString(), onRetry: () => ref.invalidate(_staffPerfProvider)),
      data: (data) {
        final staff =
            (data['staff'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        if (staff.isEmpty) {
          return const Center(
            child: Text('No staff data available',
                style: TextStyle(color: AppColors.mutedForeground)),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: LayoutBuilder(builder: (ctx, box) {
            final wide = box.maxWidth >= 700;
            return Column(
              children: [
                if (wide) _StaffPerformanceHeader(),
                if (wide) const SizedBox(height: 12),
                ...staff.map((s) => wide
                    ? _StaffPerformanceCard(data: s)
                    : _StaffPerformanceCardCompact(data: s)),
              ],
            );
          }),
        );
      },
    );
  }
}

class _RevenueLineChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _RevenueLineChart({required this.data});

  @override
  Widget build(BuildContext context) {
    return _ChartCard(
      icon: Icons.show_chart,
      iconColor: AppColors.chart1,
      title: 'Revenue by Month',
      child: SizedBox(
        height: 200,
        child: data.isEmpty
            ? const Center(child: Text('No data', style: TextStyle(color: AppColors.mutedForeground)))
            : LineChart(LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.border, strokeWidth: 0.5),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      getTitlesWidget: (val, _) => Text(
                        _fmtNum(val),
                        style: const TextStyle(color: AppColors.mutedForeground, fontSize: 10),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: (data.length / 6).ceilToDouble(),
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= data.length) return const Text('');
                        return Text(
                          data[idx]['month']?.toString() ?? '',
                          style: const TextStyle(color: AppColors.mutedForeground, fontSize: 10),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) {
                      final rev = (e.value['revenue'] as num?)?.toDouble() ?? 0;
                      return FlSpot(e.key.toDouble(), rev);
                    }).toList(),
                    isCurved: true,
                    color: AppColors.chart1,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.chart1.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              )),
      ),
    );
  }
}

class _OccupancyBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _OccupancyBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    return _ChartCard(
      icon: Icons.bar_chart_outlined,
      iconColor: AppColors.chart2,
      title: 'Occupancy by Day',
      child: SizedBox(
        height: 160,
        child: data.isEmpty
            ? const Center(child: Text('No data', style: TextStyle(color: AppColors.mutedForeground)))
            : BarChart(BarChartData(
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.border, strokeWidth: 0.5),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= data.length) return const Text('');
                        return Text(
                          data[idx]['day']?.toString() ?? '',
                          style: const TextStyle(color: AppColors.mutedForeground, fontSize: 10),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (val, _) => Text(
                        '${val.toInt()}%',
                        style: const TextStyle(color: AppColors.mutedForeground, fontSize: 10),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: data.asMap().entries.map((e) {
                  final occ = (e.value['occupancy'] as num?)?.toDouble() ?? 0;
                  return BarChartGroupData(x: e.key, barRods: [
                    BarChartRodData(
                      toY: occ,
                      color: AppColors.chart2,
                      width: 18,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ]);
                }).toList(),
              )),
      ),
    );
  }
}

class _TopServicesPie extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _TopServicesPie({required this.data});

  static const _colors = [
    AppColors.chart1,
    AppColors.chart2,
    AppColors.chart3,
    AppColors.chart4,
    AppColors.chart5,
  ];

  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(
        0, (s, e) => s + ((e['count'] as num?)?.toDouble() ?? 0));

    return _ChartCard(
      icon: Icons.pie_chart_outline,
      iconColor: AppColors.chart3,
      title: 'Top Services',
      child: data.isEmpty
          ? const Center(child: Text('No data', style: TextStyle(color: AppColors.mutedForeground)))
          : Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: PieChart(PieChartData(
                    sections: data.asMap().entries.map((e) {
                      final count = (e.value['count'] as num?)?.toDouble() ?? 0;
                      return PieChartSectionData(
                        value: count,
                        color: _colors[e.key % _colors.length],
                        radius: 44,
                        showTitle: false,
                      );
                    }).toList(),
                    sectionsSpace: 2,
                    centerSpaceRadius: 20,
                  )),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: data.asMap().entries.map((e) {

                      final name = e.value['service']?.toString() ?? 'Service';
                      final count = (e.value['count'] as num?)?.toDouble() ?? 0;
                      final pct = total > 0 ? (count / total * 100) : 0;
                      final color = _colors[e.key % _colors.length];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(color: AppColors.foreground, fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${count.toInt()} (${pct.toStringAsFixed(0)}%)',
                              style: const TextStyle(color: AppColors.mutedForeground, fontSize: 11),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }
}

class _DailyRevenueChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _DailyRevenueChart({required this.data});

  @override
  Widget build(BuildContext context) {
    return _ChartCard(
      icon: Icons.trending_up,
      iconColor: AppColors.chart1,
      title: 'Daily Revenue (last 30 days)',
      child: SizedBox(
        height: 200,
        child: data.isEmpty
            ? const Center(child: Text('No data', style: TextStyle(color: AppColors.mutedForeground)))
            : BarChart(BarChartData(
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.border, strokeWidth: 0.5),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: (data.length / 6).ceilToDouble(),
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= data.length) return const Text('');
                        final date = data[idx]['date']?.toString() ?? '';
                        return Text(
                          date.length >= 10 ? date.substring(5) : date,
                          style: const TextStyle(color: AppColors.mutedForeground, fontSize: 9),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      getTitlesWidget: (val, _) => Text(
                        _fmtNum(val),
                        style: const TextStyle(color: AppColors.mutedForeground, fontSize: 10),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: data.asMap().entries.map((e) {
                  final rev = (e.value['revenue'] as num?)?.toDouble() ?? 0;
                  return BarChartGroupData(x: e.key, barRods: [
                    BarChartRodData(
                      toY: rev,
                      color: AppColors.chart1,
                      width: 6,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                    ),
                  ]);
                }).toList(),
              )),
      ),
    );
  }
}

class _RevenueByServiceList extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _RevenueByServiceList({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final maxRev = data.fold<double>(0, (m, e) {
      final rev = (e['revenue'] as num?)?.toDouble() ?? 0;
      return rev > m ? rev : m;
    });

    return _ChartCard(
      icon: Icons.content_cut_outlined,
      iconColor: AppColors.chart4,
      title: 'Revenue by Service',
      child: Column(
        children: data.map((s) {
          final name = s['serviceName']?.toString() ?? 'Service';
          final rev = (s['revenue'] as num?)?.toDouble() ?? 0;
          final bookings = (s['bookings'] as num?)?.toInt() ?? 0;
          final pct = maxRev > 0 ? rev / maxRev : 0.0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(name,
                          style: const TextStyle(color: AppColors.foreground, fontSize: 13)),
                    ),
                    Text(
                      '${_fmtRsd(rev)} · $bookings appts',
                      style: const TextStyle(color: AppColors.mutedForeground, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: pct,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation(AppColors.chart4),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ServicesTable extends StatelessWidget {
  final List<Map<String, dynamic>> services;
  const _ServicesTable({required this.services});

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return const Center(
        child: Text('No service data', style: TextStyle(color: AppColors.mutedForeground)),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: const [
                Expanded(
                    flex: 3,
                    child: Text('Service',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.mutedForeground, fontSize: 12, fontWeight: FontWeight.w600))),
                Expanded(
                    flex: 2,
                    child: Text('Bookings',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.mutedForeground, fontSize: 12, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.right)),
                Expanded(
                    flex: 3,
                    child: Text('Revenue',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.mutedForeground, fontSize: 12, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.right)),
                Expanded(
                    flex: 2,
                    child: Text('Duration',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.mutedForeground, fontSize: 12, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.right)),
              ],
            ),
          ),
          const Divider(color: AppColors.border, height: 1),
          ...services.asMap().entries.map((entry) {
            final s = entry.value;
            final name = s['serviceName']?.toString() ?? 'Service';
            final bookings = (s['bookings'] as num?)?.toInt() ?? 0;
            final revenue = (s['revenue'] as num?)?.toDouble() ?? 0;
            final duration = (s['durationMinutes'] as num?)?.toInt() ?? 0;
            final isLast = entry.key == services.length - 1;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                          flex: 3,
                          child: Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.foreground, fontSize: 13))),
                      Expanded(
                          flex: 2,
                          child: Text('$bookings',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.foreground, fontSize: 13),
                              textAlign: TextAlign.right)),
                      Expanded(
                          flex: 3,
                          child: Text(_fmtRsd(revenue),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.chart1, fontSize: 13, fontWeight: FontWeight.w500),
                              textAlign: TextAlign.right)),
                      Expanded(
                          flex: 2,
                          child: Text('${duration}min',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.mutedForeground, fontSize: 13),
                              textAlign: TextAlign.right)),
                    ],
                  ),
                ),
                if (!isLast) const Divider(color: AppColors.border, height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _StaffPerformanceHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.sidebar,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: const [
          Expanded(
              flex: 2,
              child: Text('Staff Member',
                  style: TextStyle(color: AppColors.mutedForeground, fontSize: 12, fontWeight: FontWeight.w600))),
          Expanded(
              child: Text('Appointments',
                  style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
                  textAlign: TextAlign.center)),
          Expanded(
              child: Text('Completed',
                  style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
                  textAlign: TextAlign.center)),
          Expanded(
              child: Text('No-Shows',
                  style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
                  textAlign: TextAlign.center)),
          Expanded(
              child: Text('Revenue',
                  style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
                  textAlign: TextAlign.right)),
          Expanded(
              child: Text('Utilization',
                  style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
                  textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

class _StaffPerformanceCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _StaffPerformanceCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final name = data['staffName']?.toString() ?? 'Staff';
    final total = (data['totalAppointments'] as num?)?.toInt() ?? 0;
    final completed = (data['completedAppointments'] as num?)?.toInt() ?? 0;
    final noShows = (data['noShows'] as num?)?.toInt() ?? 0;
    final revenue = (data['revenue'] as num?)?.toDouble() ?? 0;
    final utilization = (data['utilizationRate'] as num?)?.toDouble() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.sidebarPrimary.withValues(alpha: 0.15),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(color: AppColors.sidebarPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(name,
                      style: const TextStyle(color: AppColors.foreground, fontSize: 13, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text('$total',
                style: const TextStyle(color: AppColors.foreground, fontSize: 13),
                textAlign: TextAlign.center),
          ),
          Expanded(
            child: Text('$completed',
                style: const TextStyle(color: AppColors.chart2, fontSize: 13),
                textAlign: TextAlign.center),
          ),
          Expanded(
            child: Text('$noShows',
                style: TextStyle(
                    color: noShows > 0 ? AppColors.destructive : AppColors.mutedForeground,
                    fontSize: 13),
                textAlign: TextAlign.center),
          ),
          Expanded(
            child: Text(_fmtRsd(revenue),
                style: const TextStyle(color: AppColors.chart1, fontSize: 13, fontWeight: FontWeight.w500),
                textAlign: TextAlign.right),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${utilization.toStringAsFixed(0)}%',
                    style: const TextStyle(color: AppColors.foreground, fontSize: 13)),
                const SizedBox(height: 2),
                LinearProgressIndicator(
                  value: utilization / 100,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation(
                      utilization > 70 ? AppColors.chart2 : AppColors.warning),
                  minHeight: 3,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffPerformanceCardCompact extends StatelessWidget {
  final Map<String, dynamic> data;
  const _StaffPerformanceCardCompact({required this.data});

  @override
  Widget build(BuildContext context) {
    final name = data['staffName']?.toString() ?? 'Staff';
    final total = (data['totalAppointments'] as num?)?.toInt() ?? 0;
    final completed = (data['completedAppointments'] as num?)?.toInt() ?? 0;
    final noShows = (data['noShows'] as num?)?.toInt() ?? 0;
    final revenue = (data['revenue'] as num?)?.toDouble() ?? 0;
    final utilization = (data['utilizationRate'] as num?)?.toDouble() ?? 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.sidebarPrimary.withValues(alpha: 0.15),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(color: AppColors.sidebarPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.foreground, fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Text('${utilization.toStringAsFixed(0)}%',
                  style: const TextStyle(color: AppColors.foreground, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: utilization / 100,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation(
                utilization > 70 ? AppColors.chart2 : AppColors.warning),
            minHeight: 3,
            borderRadius: BorderRadius.circular(2),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _StatChip(label: 'Appointments', value: '$total'),
              _StatChip(
                  label: 'Completed',
                  value: '$completed',
                  valueColor: AppColors.chart2),
              _StatChip(
                  label: 'No-Shows',
                  value: '$noShows',
                  valueColor: noShows > 0 ? AppColors.destructive : null),
              _StatChip(
                  label: 'Revenue',
                  value: _fmtRsd(revenue),
                  valueColor: AppColors.chart1),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _StatChip({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.mutedForeground, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: valueColor ?? AppColors.foreground,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.mutedForeground, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueKpiCard extends StatelessWidget {
  final String label;
  final double value;
  const _RevenueKpiCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.mutedForeground, fontSize: 12)),
          const SizedBox(height: 4),
          Text(_fmtRsd(value),
              style: const TextStyle(
                  color: AppColors.chart1, fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget child;

  const _ChartCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.child,
  });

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
              Icon(icon, color: iconColor, size: 16),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      color: AppColors.foreground, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.destructive, size: 40),
          const SizedBox(height: 12),
          Text(error,
              style: const TextStyle(color: AppColors.mutedForeground),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

String _fmtNum(double v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
  return v.toStringAsFixed(0);
}

String _fmtRsd(double v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M RSD';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K RSD';
  return '${v.toStringAsFixed(0)} RSD';
}
