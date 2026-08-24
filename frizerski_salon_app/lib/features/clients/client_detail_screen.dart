import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/appointment_list_widget.dart';

final clientDetailProvider =
    FutureProvider.family<Client, String>((ref, id) async {
  final data = await apiClient.getClient(id);
  return Client.fromJson(data);
});

final clientAppointmentsProvider =
    FutureProvider.family<List<Appointment>, String>((ref, clientId) async {

  final from = DateTime.now().subtract(const Duration(days: 365)).toUtc().toIso8601String();
  final to = DateTime.now().add(const Duration(days: 90)).toUtc().toIso8601String();
  final data =
      await apiClient.getAppointments(from: from, to: to);
  final all = data
      .map((e) => Appointment.fromJson(e as Map<String, dynamic>))
      .toList();
  return all.where((a) => a.clientId == clientId).toList();
});

class ClientDetailScreen extends ConsumerWidget {
  final String clientId;
  const ClientDetailScreen({super.key, required this.clientId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientAsync = ref.watch(clientDetailProvider(clientId));
    final appointmentsAsync =
        ref.watch(clientAppointmentsProvider(clientId));

    return AppScaffold(
      title: 'Client Detail',
      actions: [
        IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.mutedForeground),
          onPressed: () => context.go('/clients'),
        ),
      ],
      child: clientAsync.when(
        loading: () => const Center(
            child:
                CircularProgressIndicator(color: AppColors.sidebarPrimary)),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  color: AppColors.destructive, size: 40),
              const SizedBox(height: 12),
              Text(e.toString(),
                  style:
                      const TextStyle(color: AppColors.mutedForeground)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(clientDetailProvider(clientId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (client) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ClientHeader(client: client),
              const SizedBox(height: 24),
              _ClientInfoCard(client: client),
              const SizedBox(height: 24),
              _EditClientSection(client: client, ref: ref),
              const SizedBox(height: 24),
              _StatsRow(client: client),
              const SizedBox(height: 24),
              _AppointmentHistory(
                clientId: clientId,
                appointmentsAsync: appointmentsAsync,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClientHeader extends StatelessWidget {
  final Client client;
  const _ClientHeader({required this.client});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: AppColors.sidebarPrimary.withOpacity(0.15),
          child: Text(
            client.firstName.isNotEmpty
                ? client.firstName[0].toUpperCase()
                : '?',
            style: const TextStyle(
              color: AppColors.sidebarPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 28,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                client.fullName,
                style: const TextStyle(
                  color: AppColors.foreground,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Client since ${_formatDate(client.createdAt)}',
                style: const TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 13,
                ),
              ),
              if (client.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: client.tags
                      .map((tag) => Chip(
                            label: Text(tag,
                                style: const TextStyle(fontSize: 11)),
                            padding: EdgeInsets.zero,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('MMM y').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }
}

class _ClientInfoCard extends StatelessWidget {
  final Client client;
  const _ClientInfoCard({required this.client});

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
          const Text(
            'Contact Information',
            style: TextStyle(
              color: AppColors.foreground,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          _InfoRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: client.email),
          _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: client.phone),
          if (client.lastVisit != null)
            _InfoRow(
              icon: Icons.access_time_outlined,
              label: 'Last Visit',
              value: _formatDate(client.lastVisit!),
            ),
          if (client.notes?.isNotEmpty ?? false)
            _InfoRow(
                icon: Icons.notes,
                label: 'Notes',
                value: client.notes!),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('MMM d, y').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.mutedForeground),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(label,
                style: const TextStyle(
                    color: AppColors.mutedForeground, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: AppColors.foreground, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final Client client;
  const _StatsRow({required this.client});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Total Visits',
            value: '${client.totalVisits}',
            icon: Icons.event_available_outlined,
            color: AppColors.chart2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: 'No-Shows',
            value: '${client.noShowCount}',
            icon: Icons.event_busy_outlined,
            color: client.noShowCount > 0
                ? AppColors.destructive
                : AppColors.mutedForeground,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(label,
                  style: const TextStyle(
                      color: AppColors.mutedForeground, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppointmentHistory extends StatelessWidget {
  final String clientId;
  final AsyncValue<List<Appointment>> appointmentsAsync;
  const _AppointmentHistory(
      {required this.clientId, required this.appointmentsAsync});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Appointment History',
          style: TextStyle(
            color: AppColors.foreground,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        appointmentsAsync.when(
          loading: () => const Center(
              child: CircularProgressIndicator(
                  color: AppColors.sidebarPrimary)),
          error: (e, _) => Text('Error loading appointments: $e',
              style: const TextStyle(color: AppColors.destructive)),
          data: (appointments) =>
              AppointmentListWidget(appointments: appointments),
        ),
      ],
    );
  }
}

class _EditClientSection extends StatefulWidget {
  final Client client;
  final WidgetRef ref;
  const _EditClientSection({required this.client, required this.ref});

  @override
  State<_EditClientSection> createState() => _EditClientSectionState();
}

class _EditClientSectionState extends State<_EditClientSection> {
  bool _expanded = false;
  bool _loading = false;
  late TextEditingController _firstNameCtrl;
  late TextEditingController _lastNameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    _firstNameCtrl = TextEditingController(text: c.firstName);
    _lastNameCtrl = TextEditingController(text: c.lastName);
    _emailCtrl = TextEditingController(text: c.email);
    _phoneCtrl = TextEditingController(text: c.phone);
    _notesCtrl = TextEditingController(text: c.notes ?? '');
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await apiClient.updateClient(widget.client.id, {
        'firstName': _firstNameCtrl.text.trim(),
        'lastName': _lastNameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
      });
      widget.ref.invalidate(clientDetailProvider(widget.client.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Client updated'),
            backgroundColor: AppColors.success,
          ),
        );
        setState(() => _expanded = false);
      }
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
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ListTile(
            title: const Text('Edit Client',
                style: TextStyle(
                    color: AppColors.foreground, fontWeight: FontWeight.w600)),
            trailing: Icon(
              _expanded
                  ? Icons.keyboard_arrow_up
                  : Icons.keyboard_arrow_down,
              color: AppColors.mutedForeground,
            ),
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded) ...[
            const Divider(color: AppColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _firstNameCtrl,
                          style:
                              const TextStyle(color: AppColors.foreground),
                          decoration:
                              const InputDecoration(labelText: 'First Name'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _lastNameCtrl,
                          style:
                              const TextStyle(color: AppColors.foreground),
                          decoration:
                              const InputDecoration(labelText: 'Last Name'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: AppColors.foreground),
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: AppColors.foreground),
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: AppColors.foreground),
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () =>
                            setState(() => _expanded = false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _loading ? null : _save,
                        child: _loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Save Changes'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
