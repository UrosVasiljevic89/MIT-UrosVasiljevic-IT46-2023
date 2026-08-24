import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_scaffold.dart';

final clientSearchProvider = StateProvider<String>((ref) => '');

final clientsProvider = FutureProvider.family<List<Client>, String>((ref, search) async {
  final data = await apiClient.getClients(search: search.isEmpty ? null : search);
  return data.map((e) => Client.fromJson(e as Map<String, dynamic>)).toList();
});

final addClientDialogProvider = StateProvider<bool>((ref) => false);

class ClientsScreen extends ConsumerWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(clientSearchProvider);
    final clientsAsync = ref.watch(clientsProvider(search));

    return AppScaffold(
      title: 'Clients',
      actions: [
        ElevatedButton.icon(
          onPressed: () => _showAddClientDialog(context, ref),
          icon: const Icon(Icons.person_add_outlined, size: 16),
          label: const Text('Add Client'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
        const SizedBox(width: 8),
      ],
      child: Column(
        children: [

          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              style: const TextStyle(color: AppColors.foreground),
              decoration: const InputDecoration(
                hintText: 'Search clients by name, email, or phone...',
                prefixIcon: Icon(Icons.search,
                    color: AppColors.mutedForeground, size: 20),
              ),
              onChanged: (v) {
                ref.read(clientSearchProvider.notifier).state = v;
              },
            ),
          ),
          Expanded(
            child: clientsAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.sidebarPrimary)),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        color: AppColors.destructive, size: 40),
                    const SizedBox(height: 12),
                    Text(e.toString(),
                        style: const TextStyle(
                            color: AppColors.mutedForeground)),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          ref.invalidate(clientsProvider(search)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (clients) {
                if (clients.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline,
                            color: AppColors.mutedForeground, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          search.isEmpty
                              ? 'No clients yet'
                              : 'No clients found for "$search"',
                          style: const TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 16),
                        ),
                        if (search.isEmpty) ...[
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () =>
                                _showAddClientDialog(context, ref),
                            icon: const Icon(Icons.person_add_outlined,
                                size: 16),
                            label: const Text('Add First Client'),
                          ),
                        ],
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: clients.length,
                  itemBuilder: (ctx, i) =>
                      _ClientCard(client: clients[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddClientDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => _AddClientDialog(
        onSaved: () => ref.invalidate(clientsProvider),
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  final Client client;
  const _ClientCard({required this.client});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/clients/${client.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.sidebarPrimary.withOpacity(0.15),
              child: Text(
                client.firstName.isNotEmpty
                    ? client.firstName[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: AppColors.sidebarPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    client.fullName,
                    style: const TextStyle(
                      color: AppColors.foreground,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    client.email,
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    client.phone,
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${client.totalVisits} visits',
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                if (client.noShowCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${client.noShowCount} no-show',
                      style: const TextStyle(
                        color: AppColors.destructive,
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (client.lastVisit != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(client.lastVisit!),
                    style: const TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right,
                color: AppColors.mutedForeground, size: 20),
          ],
        ),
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

class _AddClientDialog extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _AddClientDialog({required this.onSaved});

  @override
  ConsumerState<_AddClientDialog> createState() => _AddClientDialogState();
}

class _AddClientDialogState extends ConsumerState<_AddClientDialog> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _loading = false;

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
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await apiClient.createClient({
        'firstName': _firstNameCtrl.text.trim(),
        'lastName': _lastNameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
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
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('Add New Client',
          style: TextStyle(color: AppColors.foreground)),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Field(
                      controller: _firstNameCtrl,
                      label: 'First Name',
                      required: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Field(
                      controller: _lastNameCtrl,
                      label: 'Last Name',
                      required: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Field(
                controller: _emailCtrl,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                required: true,
              ),
              const SizedBox(height: 12),
              _Field(
                controller: _phoneCtrl,
                label: 'Phone',
                keyboardType: TextInputType.phone,
                required: true,
              ),
              const SizedBox(height: 12),
              _Field(
                controller: _notesCtrl,
                label: 'Notes',
                maxLines: 3,
              ),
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
          onPressed: _loading ? null : _save,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child:
                      CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Add Client'),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool required;
  final TextInputType? keyboardType;
  final int? maxLines;

  const _Field({
    required this.controller,
    required this.label,
    this.required = false,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(color: AppColors.foreground),
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (v) =>
              (v == null || v.trim().isEmpty) ? '$label is required' : null
          : null,
    );
  }
}
