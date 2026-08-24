import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/settings_providers.dart';
import '../../core/auth/auth_provider.dart';
import '../../shared/widgets/app_scaffold.dart';

enum CalendarView { day, week, month }

final calendarViewProvider = StateProvider<CalendarView>(
  (ref) => CalendarView.week,
);
final selectedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());
final focusedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());
final calendarShowWeekendsProvider = StateProvider<bool>((ref) => true);
final calendarSelectedStaffProvider = StateProvider<Set<String>>(
  (ref) => const {},
);

final _calendarStaffProvider = FutureProvider<List<Staff>>((ref) async {
  final data = await apiClient.getStaff();
  return data.map((e) => Staff.fromJson(e as Map<String, dynamic>)).toList();
});

final calendarAppointmentsProvider =
    FutureProvider.family<List<Appointment>, DateTimeRange>((ref, range) async {
      final from = range.start.toUtc().toIso8601String();
      final to = range.end.toUtc().toIso8601String();
      final user = ref.watch(currentUserProvider);

      final staffId = user?.role == UserRole.STAFF ? user?.id : null;
      final data = await apiClient.getAppointments(
        from: from,
        to: to,
        staffId: staffId,
      );
      return data
          .map((e) => Appointment.fromJson(e as Map<String, dynamic>))
          .toList();
    });

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppScaffold(
      title: 'Calendar',
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 700) {

            return const _CalendarMainPanel();
          }
          return const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CalendarLeftPanel(),
              VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
              Expanded(child: _CalendarMainPanel()),
            ],
          );
        },
      ),
    );
  }
}

void _openCalendarFilters(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sidebar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: const _CalendarLeftPanel(),
    ),
  );
}

class _CalendarLeftPanel extends ConsumerStatefulWidget {
  const _CalendarLeftPanel();

  @override
  ConsumerState<_CalendarLeftPanel> createState() => _CalendarLeftPanelState();
}

class _CalendarLeftPanelState extends ConsumerState<_CalendarLeftPanel> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleStaff(String id, List<Staff> allStaff) {
    final current = ref.read(calendarSelectedStaffProvider);
    if (current.isEmpty) {
      final rest = allStaff.map((s) => s.id).where((sid) => sid != id).toSet();
      ref.read(calendarSelectedStaffProvider.notifier).state = rest;
    } else {
      final updated = Set<String>.from(current);
      if (updated.contains(id)) {
        updated.remove(id);
        ref.read(calendarSelectedStaffProvider.notifier).state = updated.isEmpty
            ? const {}
            : updated;
      } else {
        updated.add(id);
        ref.read(calendarSelectedStaffProvider.notifier).state =
            updated.length == allStaff.length ? const {} : updated;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = ref.watch(selectedDayProvider);
    final focusedDay = ref.watch(focusedDayProvider);
    final staffAsync = ref.watch(_calendarStaffProvider);
    final selectedIds = ref.watch(calendarSelectedStaffProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isStaff = currentUser?.role == UserRole.STAFF;

    return SizedBox(
      width: 272,
      child: Column(
        children: [

          TableCalendar(
            firstDay: DateTime(2020),
            lastDay: DateTime(2030),
            focusedDay: focusedDay,
            selectedDayPredicate: (d) => isSameDay(d, selectedDay),
            calendarFormat: CalendarFormat.month,
            rowHeight: 30,
            daysOfWeekHeight: 20,
            onDaySelected: (sel, foc) {
              ref.read(selectedDayProvider.notifier).state = sel;
              ref.read(focusedDayProvider.notifier).state = foc;
            },
            onPageChanged: (foc) =>
                ref.read(focusedDayProvider.notifier).state = foc,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                color: AppColors.foreground,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              leftChevronIcon: Icon(
                Icons.chevron_left,
                color: AppColors.mutedForeground,
                size: 16,
              ),
              rightChevronIcon: Icon(
                Icons.chevron_right,
                color: AppColors.mutedForeground,
                size: 16,
              ),
              headerPadding: EdgeInsets.symmetric(vertical: 6),
            ),
            calendarStyle: CalendarStyle(
              defaultTextStyle: const TextStyle(
                color: AppColors.foreground,
                fontSize: 11,
              ),
              weekendTextStyle: const TextStyle(
                color: AppColors.foreground,
                fontSize: 11,
              ),
              outsideTextStyle: const TextStyle(
                color: AppColors.mutedForeground,
                fontSize: 11,
              ),
              outsideDaysVisible: true,
              selectedDecoration: const BoxDecoration(
                color: AppColors.sidebarPrimary,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: AppColors.sidebarPrimary.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
              cellMargin: const EdgeInsets.all(1),
            ),
            daysOfWeekStyle: const DaysOfWeekStyle(
              weekdayStyle: TextStyle(
                color: AppColors.mutedForeground,
                fontSize: 10,
              ),
              weekendStyle: TextStyle(
                color: AppColors.mutedForeground,
                fontSize: 10,
              ),
            ),
          ),

          const Divider(color: AppColors.border, height: 1),

          if (isStaff) ...[

            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    size: 16,
                    color: AppColors.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Showing your calendar only',
                      style: const TextStyle(
                        color: AppColors.mutedForeground,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[

            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: SizedBox(
                height: 34,
                child: TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search Users',
                    hintStyle: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 16,
                      color: AppColors.mutedForeground,
                    ),
                    filled: true,
                    fillColor: AppColors.secondary,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.sidebarPrimary,
                      ),
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v.toLowerCase()),
                ),
              ),
            ),

            staffAsync.maybeWhen(
              data: (staff) => InkWell(
                onTap: () =>
                    ref.read(calendarSelectedStaffProvider.notifier).state =
                        const {},
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: selectedIds.isEmpty,
                        onChanged: (_) =>
                            ref
                                    .read(
                                      calendarSelectedStaffProvider.notifier,
                                    )
                                    .state =
                                const {},
                        activeColor: AppColors.sidebarPrimary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const Text(
                        'Select all',
                        style: TextStyle(
                          color: AppColors.foreground,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),

            const Divider(color: AppColors.border, height: 1),

            Expanded(
              child: staffAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.sidebarPrimary,
                    strokeWidth: 2,
                  ),
                ),
                error: (e, _) => const Center(
                  child: Text(
                    'Error loading staff',
                    style: TextStyle(color: AppColors.mutedForeground),
                  ),
                ),
                data: (staff) {
                  final visible = _query.isEmpty
                      ? staff
                      : staff
                            .where((s) => s.name.toLowerCase().contains(_query))
                            .toList();
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: visible.length,
                    itemBuilder: (ctx, i) {
                      final s = visible[i];
                      Color c = AppColors.sidebarPrimary;
                      if (s.color != null) {
                        try {
                          c = Color(
                            int.parse(s.color!.replaceAll('#', '0xFF')),
                          );
                        } catch (_) {}
                      }
                      final checked =
                          selectedIds.isEmpty || selectedIds.contains(s.id);
                      return InkWell(
                        onTap: () => _toggleStaff(s.id, staff),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: checked,
                                onChanged: (_) => _toggleStaff(s.id, staff),
                                activeColor: c,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              CircleAvatar(
                                radius: 11,
                                backgroundColor: c,
                                backgroundImage:
                                    (s.avatar != null && s.avatar!.isNotEmpty)
                                    ? NetworkImage(fixMediaUrl(s.avatar!))
                                    : null,
                                child: (s.avatar == null || s.avatar!.isEmpty)
                                    ? Text(
                                        s.name.isNotEmpty
                                            ? s.name[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.name,
                                  style: const TextStyle(
                                    color: AppColors.foreground,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalendarMainPanel extends ConsumerWidget {
  const _CalendarMainPanel();

  DateTimeRange _buildRange(
    CalendarView view,
    DateTime selectedDay,
    DateTime focusedDay,
  ) {
    switch (view) {
      case CalendarView.month:
        return DateTimeRange(
          start: DateTime(focusedDay.year, focusedDay.month, 1),
          end: DateTime(focusedDay.year, focusedDay.month + 1, 0, 23, 59, 59),
        );
      case CalendarView.week:
        final ws = DateTime(
          selectedDay.year,
          selectedDay.month,
          selectedDay.day,
        ).subtract(Duration(days: selectedDay.weekday - 1));
        return DateTimeRange(
          start: ws,
          end: DateTime(ws.year, ws.month, ws.day + 6, 23, 59, 59),
        );
      case CalendarView.day:
        return DateTimeRange(
          start: DateTime(selectedDay.year, selectedDay.month, selectedDay.day),
          end: DateTime(
            selectedDay.year,
            selectedDay.month,
            selectedDay.day,
            23,
            59,
            59,
          ),
        );
    }
  }

  String _periodText(
    CalendarView view,
    DateTime selectedDay,
    DateTime focusedDay,
  ) {
    switch (view) {
      case CalendarView.month:
        return DateFormat('MMMM yyyy').format(focusedDay);
      case CalendarView.week:
        final ws = selectedDay.subtract(
          Duration(days: selectedDay.weekday - 1),
        );
        final we = ws.add(const Duration(days: 6));
        return ws.month == we.month
            ? '${DateFormat('MMMM d').format(ws)} – ${we.day}, ${we.year}'
            : '${DateFormat('MMM d').format(ws)} – ${DateFormat('MMM d, yyyy').format(we)}';
      case CalendarView.day:
        return DateFormat('EEEE, MMMM d, yyyy').format(selectedDay);
    }
  }

  void _goPrev(WidgetRef ref, CalendarView view) {
    switch (view) {
      case CalendarView.month:
        final fd = ref.read(focusedDayProvider);
        ref.read(focusedDayProvider.notifier).state = DateTime(
          fd.year,
          fd.month - 1,
        );
      case CalendarView.week:
        ref.read(selectedDayProvider.notifier).state = ref
            .read(selectedDayProvider)
            .subtract(const Duration(days: 7));
      case CalendarView.day:
        ref.read(selectedDayProvider.notifier).state = ref
            .read(selectedDayProvider)
            .subtract(const Duration(days: 1));
    }
  }

  void _goNext(WidgetRef ref, CalendarView view) {
    switch (view) {
      case CalendarView.month:
        final fd = ref.read(focusedDayProvider);
        ref.read(focusedDayProvider.notifier).state = DateTime(
          fd.year,
          fd.month + 1,
        );
      case CalendarView.week:
        ref.read(selectedDayProvider.notifier).state = ref
            .read(selectedDayProvider)
            .add(const Duration(days: 7));
      case CalendarView.day:
        ref.read(selectedDayProvider.notifier).state = ref
            .read(selectedDayProvider)
            .add(const Duration(days: 1));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(calendarViewProvider);
    final selectedDay = ref.watch(selectedDayProvider);
    final focusedDay = ref.watch(focusedDayProvider);
    final showWeekends = ref.watch(calendarShowWeekendsProvider);
    final selectedIds = ref.watch(calendarSelectedStaffProvider);
    final isNarrow = MediaQuery.of(context).size.width < 700;

    final range = _buildRange(view, selectedDay, focusedDay);
    final appointmentsAsync = ref.watch(calendarAppointmentsProvider(range));

    return Column(
      children: [

        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            color: AppColors.sidebar,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isNarrow) ...[
                  IconButton(
                    onPressed: () => _openCalendarFilters(context),
                    icon: const Icon(
                      Icons.tune,
                      color: AppColors.mutedForeground,
                      size: 20,
                    ),
                    tooltip: 'Filters',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  _periodText(view, selectedDay, focusedDay),
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                _CalNavBtn(Icons.chevron_left, () => _goPrev(ref, view)),
                const SizedBox(width: 4),
                OutlinedButton(
                  onPressed: () {
                    final now = DateTime.now();
                    ref.read(selectedDayProvider.notifier).state = now;
                    ref.read(focusedDayProvider.notifier).state = now;
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 0,
                    ),
                    side: const BorderSide(color: AppColors.border),
                    foregroundColor: AppColors.foreground,
                    minimumSize: const Size(0, 30),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  child: const Text('Today'),
                ),
                const SizedBox(width: 4),
                _CalNavBtn(Icons.chevron_right, () => _goNext(ref, view)),
                const SizedBox(width: 16),

                Container(
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: CalendarView.values.map((v) {
                      final sel = view == v;
                      return GestureDetector(
                        onTap: () =>
                            ref.read(calendarViewProvider.notifier).state = v,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.sidebarPrimary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            v.name[0].toUpperCase() + v.name.substring(1),
                            style: TextStyle(
                              color: sel
                                  ? Colors.white
                                  : AppColors.mutedForeground,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: 6),

                ...['Sat', 'Sun'].map(
                  (label) => Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: GestureDetector(
                      onTap: () =>
                          ref
                                  .read(calendarShowWeekendsProvider.notifier)
                                  .state =
                              !showWeekends,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: showWeekends
                              ? AppColors.sidebarPrimary.withOpacity(0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: showWeekends
                                ? AppColors.sidebarPrimary.withOpacity(0.4)
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            color: showWeekends
                                ? AppColors.sidebarPrimary
                                : AppColors.mutedForeground,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => _NewAppointmentDialog(
                      initialDate: selectedDay,
                      onSaved: () =>
                          ref.invalidate(calendarAppointmentsProvider),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('New Event'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        Expanded(
          child: appointmentsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.sidebarPrimary),
            ),
            error: (e, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.destructive,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    e.toString(),
                    style: const TextStyle(color: AppColors.mutedForeground),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () =>
                        ref.invalidate(calendarAppointmentsProvider(range)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: (all) {
              final apts = selectedIds.isEmpty
                  ? all
                  : all.where((a) => selectedIds.contains(a.staffId)).toList();
              switch (view) {
                case CalendarView.month:
                  return _MonthView(
                    appointments: apts,
                    focusedDay: focusedDay,
                    selectedDay: selectedDay,
                    ref: ref,
                  );
                case CalendarView.week:
                  return _WeekView(
                    appointments: apts,
                    selectedDay: selectedDay,
                    ref: ref,
                    showWeekends: showWeekends,
                  );
                case CalendarView.day:
                  return _DayView(appointments: apts, day: selectedDay);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _CalNavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CalNavBtn(this.icon, this.onTap);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 16, color: AppColors.mutedForeground),
      ),
    );
  }
}

class _MonthView extends StatelessWidget {
  final List<Appointment> appointments;
  final DateTime focusedDay;
  final DateTime selectedDay;
  final WidgetRef ref;

  const _MonthView({
    required this.appointments,
    required this.focusedDay,
    required this.selectedDay,
    required this.ref,
  });

  List<Appointment> _forDay(DateTime d) => appointments.where((a) {
    try {
      return isSameDay(DateTime.parse(a.startTime).toLocal(), d);
    } catch (_) {
      return false;
    }
  }).toList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TableCalendar(
          firstDay: DateTime(2020),
          lastDay: DateTime(2030),
          focusedDay: focusedDay,
          selectedDayPredicate: (d) => isSameDay(d, selectedDay),
          calendarFormat: CalendarFormat.month,
          onDaySelected: (sel, foc) {
            ref.read(selectedDayProvider.notifier).state = sel;
            ref.read(focusedDayProvider.notifier).state = foc;
            ref.read(calendarViewProvider.notifier).state = CalendarView.day;
          },
          onPageChanged: (foc) =>
              ref.read(focusedDayProvider.notifier).state = foc,
          eventLoader: _forDay,
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            defaultTextStyle: const TextStyle(color: AppColors.foreground),
            weekendTextStyle: const TextStyle(color: AppColors.foreground),
            selectedDecoration: const BoxDecoration(
              color: AppColors.sidebarPrimary,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: AppColors.sidebarPrimary.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            markerDecoration: const BoxDecoration(
              color: AppColors.chart2,
              shape: BoxShape.circle,
            ),
          ),
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: TextStyle(
              color: AppColors.foreground,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            leftChevronIcon: Icon(
              Icons.chevron_left,
              color: AppColors.mutedForeground,
            ),
            rightChevronIcon: Icon(
              Icons.chevron_right,
              color: AppColors.mutedForeground,
            ),
          ),
          daysOfWeekStyle: const DaysOfWeekStyle(
            weekdayStyle: TextStyle(
              color: AppColors.mutedForeground,
              fontSize: 12,
            ),
            weekendStyle: TextStyle(
              color: AppColors.mutedForeground,
              fontSize: 12,
            ),
          ),
        ),
        const Divider(color: AppColors.border, height: 1),
        Expanded(
          child: _DayView(appointments: _forDay(selectedDay), day: selectedDay),
        ),
      ],
    );
  }
}

class _WeekView extends StatelessWidget {
  final List<Appointment> appointments;
  final DateTime selectedDay;
  final WidgetRef ref;
  final bool showWeekends;

  const _WeekView({
    required this.appointments,
    required this.selectedDay,
    required this.ref,
    required this.showWeekends,
  });

  @override
  Widget build(BuildContext context) {
    final ws = selectedDay.subtract(Duration(days: selectedDay.weekday - 1));
    final allDays = List.generate(7, (i) => ws.add(Duration(days: i)));
    final days = showWeekends ? allDays : allDays.sublist(0, 5);

    return Column(
      children: [
        Container(
          color: AppColors.sidebar,
          child: Row(
            children: [
              const SizedBox(width: 56),
              ...days.map((day) {
                final isSel = isSameDay(day, selectedDay);
                final isToday = isSameDay(day, DateTime.now());
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      ref.read(selectedDayProvider.notifier).state = day;
                      ref.read(calendarViewProvider.notifier).state =
                          CalendarView.day;
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: isSel
                          ? const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: AppColors.sidebarPrimary,
                                  width: 2,
                                ),
                              ),
                            )
                          : null,
                      child: Column(
                        children: [
                          Text(
                            DateFormat('EEE').format(day),
                            style: TextStyle(
                              color: isSel
                                  ? AppColors.sidebarPrimary
                                  : AppColors.mutedForeground,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? AppColors.sidebarPrimary
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${day.day}',
                                style: TextStyle(
                                  color: isToday
                                      ? Colors.white
                                      : isSel
                                      ? AppColors.sidebarPrimary
                                      : AppColors.foreground,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const Divider(color: AppColors.border, height: 1),
        Expanded(
          child: SingleChildScrollView(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  child: Column(
                    children: List.generate(
                      24,
                      (h) => SizedBox(
                        height: 60,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8, top: 4),
                          child: Text(
                            '${h.toString().padLeft(2, '0')}:00',
                            style: const TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ...days.map((day) {
                  final dayAppts = appointments.where((a) {
                    try {
                      return isSameDay(
                        DateTime.parse(a.startTime).toLocal(),
                        day,
                      );
                    } catch (_) {
                      return false;
                    }
                  }).toList();
                  return Expanded(
                    child: _DayColumn(day: day, appointments: dayAppts),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayColumn extends StatelessWidget {
  final DateTime day;
  final List<Appointment> appointments;
  const _DayColumn({required this.day, required this.appointments});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = isSameDay(day, now);
    final currentMinutes = now.hour * 60 + now.minute;

    return Stack(
      children: [
        Column(
          children: List.generate(
            24,
            (_) => Container(
              height: 60,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.5),
                  left: BorderSide(color: AppColors.border, width: 0.5),
                ),
              ),
            ),
          ),
        ),
        if (isToday)
          Positioned(
            top: currentMinutes.toDouble(),
            left: 0,
            right: 0,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(child: Container(height: 1.5, color: Colors.red)),
              ],
            ),
          ),
        ...appointments.map((a) => _WeekAppointmentCard(appointment: a)),
      ],
    );
  }
}

class _WeekAppointmentCard extends StatelessWidget {
  final Appointment appointment;
  const _WeekAppointmentCard({required this.appointment});

  @override
  Widget build(BuildContext context) {
    DateTime? start;
    DateTime? end;
    try {
      start = DateTime.parse(appointment.startTime).toLocal();
      end = DateTime.parse(appointment.endTime).toLocal();
    } catch (_) {
      return const SizedBox.shrink();
    }

    final topOffset = (start.hour * 60 + start.minute).toDouble();
    final height = (end.difference(start).inMinutes / 60.0) * 60;

    Color cardColor = AppColors.sidebarPrimary;
    if (appointment.staff?.color != null) {
      try {
        cardColor = Color(
          int.parse(appointment.staff!.color!.replaceAll('#', '0xFF')),
        );
      } catch (_) {}
    }

    return Positioned(
      top: topOffset,
      left: 1,
      right: 1,
      height: height.clamp(20.0, double.infinity),
      child: GestureDetector(
        onTap: () => _showDetail(context, appointment),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: cardColor.withOpacity(0.85),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appointment.client?.fullName ?? 'Client',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              if (height > 30 && (appointment.services?.isNotEmpty ?? false))
                Text(
                  appointment.services!.first.serviceName,
                  style: const TextStyle(color: Colors.white70, fontSize: 9),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, Appointment apt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => AppointmentDetailSheet(appointment: apt),
    );
  }
}

class _DayView extends StatelessWidget {
  final List<Appointment> appointments;
  final DateTime day;
  const _DayView({required this.appointments, required this.day});

  @override
  Widget build(BuildContext context) {
    final sorted = [...appointments]
      ..sort((a, b) {
        try {
          return DateTime.parse(
            a.startTime,
          ).compareTo(DateTime.parse(b.startTime));
        } catch (_) {
          return 0;
        }
      });

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          color: AppColors.sidebar,
          child: Row(
            children: [
              Text(
                DateFormat('EEEE, MMMM d').format(day),
                style: const TextStyle(
                  color: AppColors.foreground,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.sidebarPrimary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${appointments.length} appt',
                  style: const TextStyle(
                    color: AppColors.sidebarPrimary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.border, height: 1),
        Expanded(
          child: appointments.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_available,
                        color: AppColors.mutedForeground,
                        size: 48,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No appointments',
                        style: TextStyle(color: AppColors.mutedForeground),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sorted.length,
                  itemBuilder: (ctx, i) =>
                      _AppointmentDayCard(appointment: sorted[i]),
                ),
        ),
      ],
    );
  }
}

class _AppointmentDayCard extends StatelessWidget {
  final Appointment appointment;
  const _AppointmentDayCard({required this.appointment});

  @override
  Widget build(BuildContext context) {
    Color cardColor = AppColors.sidebarPrimary;
    if (appointment.staff?.color != null) {
      try {
        cardColor = Color(
          int.parse(appointment.staff!.color!.replaceAll('#', '0xFF')),
        );
      } catch (_) {}
    }
    String startStr = '';
    String endStr = '';
    try {
      startStr = DateFormat(
        'HH:mm',
      ).format(DateTime.parse(appointment.startTime).toLocal());
      endStr = DateFormat(
        'HH:mm',
      ).format(DateTime.parse(appointment.endTime).toLocal());
    } catch (_) {}

    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => AppointmentDetailSheet(appointment: appointment),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: cardColor.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 50,
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.client?.fullName ?? 'Unknown',
                    style: const TextStyle(
                      color: AppColors.foreground,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$startStr - $endStr',
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 12,
                    ),
                  ),
                  if (appointment.services?.isNotEmpty ?? false)
                    Text(
                      appointment.services!
                          .map((s) => s.serviceName)
                          .join(', '),
                      style: const TextStyle(
                        color: AppColors.mutedForeground,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (appointment.staff != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    appointment.staff!.displayName ?? appointment.staff!.name,
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 12,
                    ),
                  ),
                  _StatusChip(status: appointment.status),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color c;
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        c = AppColors.success;
      case 'CANCELLED':
        c = AppColors.destructive;
      case 'NO_SHOW':
        c = AppColors.warning;
      case 'COMPLETED':
        c = AppColors.chart2;
      default:
        c = AppColors.mutedForeground;
    }
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class AppointmentDetailSheet extends ConsumerStatefulWidget {
  final Appointment appointment;
  const AppointmentDetailSheet({super.key, required this.appointment});

  @override
  ConsumerState<AppointmentDetailSheet> createState() =>
      _AppointmentDetailSheetState();
}

class _AppointmentDetailSheetState
    extends ConsumerState<AppointmentDetailSheet> {
  bool _loading = false;
  late String _status;

  @override
  void initState() {
    super.initState();
    _status = widget.appointment.status;
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _loading = true);
    try {
      await apiClient.updateAppointmentStatus(widget.appointment.id, newStatus);
      setState(() {
        _status = newStatus;
        _loading = false;
      });
      ref.invalidate(calendarAppointmentsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to $newStatus'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final apt = widget.appointment;
    String startStr = '';
    String endStr = '';
    try {
      startStr = DateFormat(
        'HH:mm',
      ).format(DateTime.parse(apt.startTime).toLocal());
      endStr = DateFormat(
        'HH:mm',
      ).format(DateTime.parse(apt.endTime).toLocal());
    } catch (_) {}

    final statusUp = _status.toUpperCase();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Appointment Details',
                    style: TextStyle(
                      color: AppColors.foreground,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.mutedForeground,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(color: AppColors.border),
              const SizedBox(height: 4),
              _DetailRow(
                icon: Icons.person_outline,
                label: 'Client',
                value: apt.client?.fullName ?? apt.clientId,
              ),
              _DetailRow(
                icon: Icons.access_time,
                label: 'Time',
                value: '$startStr - $endStr',
              ),
              if (apt.staff != null)
                _DetailRow(
                  icon: Icons.badge_outlined,
                  label: 'Staff',
                  value: apt.staff!.displayName ?? apt.staff!.name,
                ),
              if (apt.services?.isNotEmpty ?? false)
                _DetailRow(
                  icon: Icons.content_cut_outlined,
                  label: 'Services',
                  value: apt.services!.map((s) => s.serviceName).join(', '),
                ),
              if (apt.totalPrice != null)
                _DetailRow(
                  icon: Icons.attach_money,
                  label: 'Total',
                  value: formatPrice(
                    ref
                        .watch(bookingSettingsProvider)
                        .valueOrNull
                        ?.defaultCurrency,
                    apt.totalPrice!,
                  ),
                ),
              if (apt.notes?.isNotEmpty ?? false)
                _DetailRow(
                  icon: Icons.notes,
                  label: 'Notes',
                  value: apt.notes!,
                ),
              const SizedBox(height: 12),
              _StatusBadge(status: _status),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.sidebarPrimary,
                  ),
                )
              else if (statusUp != 'COMPLETED' && statusUp != 'CANCELLED')
                Row(
                  children: [
                    if (statusUp != 'CONFIRMED')
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _updateStatus('CONFIRMED'),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Confirm'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                        ),
                      ),
                    if (statusUp != 'CONFIRMED') const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _updateStatus('CANCELLED'),
                        icon: const Icon(Icons.cancel_outlined, size: 16),
                        label: const Text('Cancel'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructive,
                          side: const BorderSide(color: AppColors.destructive),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _updateStatus('COMPLETED'),
                        icon: const Icon(Icons.done_all, size: 16),
                        label: const Text('Complete'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.chart2,
                          side: const BorderSide(color: AppColors.chart2),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.mutedForeground),
          const SizedBox(width: 10),
          SizedBox(
            width: 68,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedForeground,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.foreground, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  Color _color() {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return AppColors.success;
      case 'CANCELLED':
        return AppColors.destructive;
      case 'NO_SHOW':
        return AppColors.warning;
      case 'COMPLETED':
        return AppColors.chart2;
      default:
        return AppColors.sidebarPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _color();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withOpacity(0.3)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _NewAppointmentDialog extends StatefulWidget {
  final DateTime initialDate;
  final VoidCallback onSaved;
  const _NewAppointmentDialog({
    required this.initialDate,
    required this.onSaved,
  });

  @override
  State<_NewAppointmentDialog> createState() => _NewAppointmentDialogState();
}

class _NewAppointmentDialogState extends State<_NewAppointmentDialog> {
  final _clientSearchCtrl = TextEditingController();
  Client? _selectedClient;
  List<Client> _clientResults = [];
  bool _searchingClients = false;
  bool _showResults = false;

  List<Staff> _staff = [];
  List<Service> _services = [];
  Staff? _selectedStaff;
  Service? _selectedService;
  String? _locationId;

  late DateTime _date;
  String _timeSlot = '09:00';
  final _notesCtrl = TextEditingController();

  bool _dataLoading = true;
  bool _saving = false;

  static final List<String> _timeSlots = () {
    final s = <String>[];
    for (int h = 7; h <= 22; h++) {
      for (int m = 0; m < 60; m += 15) {
        if (h == 22 && m > 0) break;
        s.add(
          '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
        );
      }
    }
    return s;
  }();

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    final now = TimeOfDay.now();
    final totalMins = now.hour * 60 + now.minute;
    final slotMins = ((totalMins / 15).ceil() * 15).clamp(7 * 60, 22 * 60);
    final sh = slotMins ~/ 60;
    final sm = slotMins % 60;
    _timeSlot =
        '${sh.toString().padLeft(2, '0')}:${sm.toString().padLeft(2, '0')}';
    if (!_timeSlots.contains(_timeSlot)) _timeSlot = '09:00';
    _loadData();
  }

  @override
  void dispose() {
    _clientSearchCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        apiClient.getStaff(),
        apiClient.getServices(),
        apiClient.getLocations(),
      ]);
      if (mounted) {
        setState(() {
          _staff = (results[0])
              .map((e) => Staff.fromJson(e as Map<String, dynamic>))
              .toList();
          _services = (results[1])
              .map((e) => Service.fromJson(e as Map<String, dynamic>))
              .where((s) => s.active)
              .toList();
          if ((results[2]).isNotEmpty) {
            _locationId = ((results[2]).first as Map<String, dynamic>)['id']
                ?.toString();
          }
          _dataLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _dataLoading = false);
    }
  }

  Future<void> _searchClients() async {
    final q = _clientSearchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searchingClients = true;
      _showResults = true;
    });
    try {
      final data = await apiClient.getClients(search: q);
      if (mounted) {
        setState(() {
          _clientResults = data
              .map((e) => Client.fromJson(e as Map<String, dynamic>))
              .toList();
          _searchingClients = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searchingClients = false);
    }
  }

  void _selectClient(Client c) {
    setState(() {
      _selectedClient = c;
      _clientSearchCtrl.text = c.fullName;
      _showResults = false;
      _clientResults = [];
    });
  }

  void _clearClient() {
    setState(() {
      _selectedClient = null;
      _clientSearchCtrl.clear();
      _showResults = false;
      _clientResults = [];
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.sidebarPrimary,
            surface: AppColors.card,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_selectedClient == null) {
      _snack('Select a client');
      return;
    }
    if (_selectedStaff == null) {
      _snack('Select a staff member');
      return;
    }
    if (_selectedService == null) {
      _snack('Select a service');
      return;
    }
    if (_locationId == null) {
      _snack('No location found');
      return;
    }
    setState(() => _saving = true);

    final parts = _timeSlot.split(':');
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    ).toUtc();
    final end = start.add(Duration(minutes: _selectedService!.duration));

    try {
      final dayStart = DateTime(_date.year, _date.month, _date.day).toUtc();
      final dayEnd = DateTime(
        _date.year,
        _date.month,
        _date.day,
        23,
        59,
        59,
      ).toUtc();
      final existing = await apiClient.getAppointments(
        from: dayStart.toIso8601String(),
        to: dayEnd.toIso8601String(),
      );
      for (final raw in existing) {
        final apt = Appointment.fromJson(raw as Map<String, dynamic>);
        if (apt.status.toUpperCase() == 'CANCELLED') continue;
        final aptStart = DateTime.parse(apt.startTime).toUtc();
        final aptEnd = DateTime.parse(apt.endTime).toUtc();
        if (!(aptStart.isBefore(end) && aptEnd.isAfter(start))) {
          continue;
        }
        final who = apt.staffId == _selectedStaff!.id
            ? '${_selectedStaff!.name} is already booked at this time'
            : apt.clientId == _selectedClient!.id
            ? 'This client already has an appointment at this time'
            : null;
        if (who != null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Conflict: $who'),
                backgroundColor: AppColors.warning,
                duration: const Duration(seconds: 4),
              ),
            );
          }
          setState(() => _saving = false);
          return;
        }
      }
    } catch (_) {}

    try {
      await apiClient.createAppointment({
        'clientId': _selectedClient!.id,
        'staffId': _selectedStaff!.id,
        'locationId': _locationId,
        'startTime': start.toIso8601String(),
        'endTime': end.toIso8601String(),
        'serviceIds': [_selectedService!.id],
        'source': 'admin',
        if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
      });
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.destructive),
    );
  }

  String _endTimeStr() {
    if (_selectedService == null) return '';
    final parts = _timeSlot.split(':');
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    return DateFormat(
      'HH:mm',
    ).format(start.add(Duration(minutes: _selectedService!.duration)));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text(
        'New Appointment',
        style: TextStyle(color: AppColors.foreground),
      ),
      content: SizedBox(
        width: 480,
        child: _dataLoading
            ? const SizedBox(
                height: 120,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.sidebarPrimary,
                  ),
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Client *',
                      style: TextStyle(
                        color: AppColors.mutedForeground,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _clientSearchCtrl,
                            style: const TextStyle(color: AppColors.foreground),
                            decoration: InputDecoration(
                              hintText: 'Search by name or phone...',
                              hintStyle: const TextStyle(
                                color: AppColors.mutedForeground,
                                fontSize: 13,
                              ),
                              isDense: true,
                              suffixIcon: _selectedClient != null
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: AppColors.mutedForeground,
                                      ),
                                      onPressed: _clearClient,
                                    )
                                  : null,
                            ),
                            enabled: _selectedClient == null,
                            onFieldSubmitted: (_) => _searchClients(),
                          ),
                        ),
                        if (_selectedClient == null) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: _searchClients,
                            icon: _searchingClients
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.sidebarPrimary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.search,
                                    color: AppColors.mutedForeground,
                                  ),
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          IconButton(
                            onPressed: () => showDialog(
                              context: context,
                              builder: (_) => _QuickAddClientDialog(
                                onCreated: _selectClient,
                              ),
                            ),
                            icon: const Icon(
                              Icons.person_add_outlined,
                              color: AppColors.sidebarPrimary,
                              size: 20,
                            ),
                            tooltip: 'New Client',
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ],
                    ),
                    if (_showResults && _selectedClient == null) ...[
                      const SizedBox(height: 4),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 160),
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: _clientResults.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: Text(
                                  'No clients found',
                                  style: TextStyle(
                                    color: AppColors.mutedForeground,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: _clientResults.length,
                                itemBuilder: (ctx, i) {
                                  final c = _clientResults[i];
                                  return InkWell(
                                    onTap: () => _selectClient(c),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 14,
                                            backgroundColor: AppColors
                                                .sidebarPrimary
                                                .withOpacity(0.15),
                                            child: Text(
                                              c.firstName.isNotEmpty
                                                  ? c.firstName[0].toUpperCase()
                                                  : '?',
                                              style: const TextStyle(
                                                color: AppColors.sidebarPrimary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  c.fullName,
                                                  style: const TextStyle(
                                                    color: AppColors.foreground,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                if (c.phone.isNotEmpty)
                                                  Text(
                                                    c.phone,
                                                    style: const TextStyle(
                                                      color: AppColors
                                                          .mutedForeground,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerField(
                            label: 'Date',
                            value: DateFormat('EEE, MMM d, y').format(_date),
                            icon: Icons.calendar_today_outlined,
                            onTap: _pickDate,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _timeSlot,
                            dropdownColor: AppColors.card,
                            style: const TextStyle(
                              color: AppColors.foreground,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Time *',
                              prefixIcon: Icon(
                                Icons.access_time_outlined,
                                size: 16,
                                color: AppColors.mutedForeground,
                              ),
                              isDense: true,
                            ),
                            items: _timeSlots
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(t),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _timeSlot = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Staff>(
                      value: _selectedStaff,
                      dropdownColor: AppColors.card,
                      style: const TextStyle(color: AppColors.foreground),
                      decoration: const InputDecoration(labelText: 'Staff *'),
                      hint: const Text(
                        'Select staff',
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 13,
                        ),
                      ),
                      items: _staff
                          .map(
                            (s) =>
                                DropdownMenuItem(value: s, child: Text(s.name)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedStaff = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Service>(
                      value: _selectedService,
                      dropdownColor: AppColors.card,
                      style: const TextStyle(color: AppColors.foreground),
                      decoration: const InputDecoration(labelText: 'Service *'),
                      hint: const Text(
                        'Select service',
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 13,
                        ),
                      ),
                      items: _services
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text('${s.name} (${s.duration} min)'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedService = v),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      style: const TextStyle(color: AppColors.foreground),
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                      ),
                    ),
                    if (_selectedService != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.sidebarPrimary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.sidebarPrimary.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 14,
                              color: AppColors.sidebarPrimary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Consumer(
                                builder: (context, ref, _) {
                                  final currency = ref
                                      .watch(bookingSettingsProvider)
                                      .valueOrNull
                                      ?.defaultCurrency;
                                  return Text(
                                    'Duration: ${_selectedService!.duration} min  '
                                    '·  Ends at ${_endTimeStr()}  '
                                    '·  ${formatPrice(currency, _selectedService!.price, decimals: 0)}',
                                    style: const TextStyle(
                                      color: AppColors.sidebarPrimary,
                                      fontSize: 12,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Appointment'),
        ),
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: AppColors.mutedForeground),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.foreground,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAddClientDialog extends StatefulWidget {
  final void Function(Client) onCreated;
  const _QuickAddClientDialog({required this.onCreated});

  @override
  State<_QuickAddClientDialog> createState() => _QuickAddClientDialogState();
}

class _QuickAddClientDialogState extends State<_QuickAddClientDialog> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_firstNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('First name is required'),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final data = await apiClient.createClient({
        'firstName': _firstNameCtrl.text.trim(),
        'lastName': _lastNameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });
      final client = Client.fromJson(data);
      widget.onCreated(client);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text(
        'Add New Client',
        style: TextStyle(color: AppColors.foreground),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _firstNameCtrl,
                    style: const TextStyle(color: AppColors.foreground),
                    decoration: const InputDecoration(
                      labelText: 'First Name *',
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _lastNameCtrl,
                    style: const TextStyle(color: AppColors.foreground),
                    decoration: const InputDecoration(labelText: 'Last Name'),
                    textInputAction: TextInputAction.next,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: AppColors.foreground),
              decoration: const InputDecoration(labelText: 'Phone'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: AppColors.foreground),
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Add Client'),
        ),
      ],
    );
  }
}
