import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_scaffold.dart';

final tenantsProvider = FutureProvider<List<TenantListItem>>((ref) async {
  final data = await apiClient.getAdminTenants();
  return data
      .map((e) => TenantListItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

class AdminTenantsScreen extends ConsumerWidget {
  const AdminTenantsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenantsAsync = ref.watch(tenantsProvider);

    return AppScaffold(
      title: 'Tenant Management',
      actions: [
        ElevatedButton.icon(
          onPressed: () => _showCreateDialog(context, ref),
          icon: const Icon(Icons.add_business_outlined, size: 16),
          label: const Text('New Tenant'),
          style: ElevatedButton.styleFrom(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.refresh, color: AppColors.mutedForeground),
          onPressed: () => ref.invalidate(tenantsProvider),
        ),
      ],
      child: tenantsAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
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
                onPressed: () => ref.invalidate(tenantsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (tenants) {
          if (tenants.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.business_outlined,
                      color: AppColors.mutedForeground, size: 64),
                  const SizedBox(height: 16),
                  const Text('No tenants yet',
                      style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateDialog(context, ref),
                    icon: const Icon(Icons.add_business_outlined,
                        size: 16),
                    label: const Text('Create First Tenant'),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [

              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _StatBadge(
                        label: 'Total Tenants',
                        value: '${tenants.length}'),
                    const SizedBox(width: 12),
                    _StatBadge(
                        label: 'Total Locations',
                        value:
                            '${tenants.fold(0, (sum, t) => sum + t.locationCount)}'),
                    const SizedBox(width: 12),
                    _StatBadge(
                        label: 'Total Staff',
                        value:
                            '${tenants.fold(0, (sum, t) => sum + t.staffCount)}'),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding:
                      const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: tenants.length,
                  itemBuilder: (ctx, i) =>
                      _TenantCard(tenant: tenants[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => _CreateTenantDialog(
        onCreated: () => ref.invalidate(tenantsProvider),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;
  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  color: AppColors.foreground,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(
                  color: AppColors.mutedForeground, fontSize: 12)),
        ],
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  final TenantListItem tenant;
  const _TenantCard({required this.tenant});

  String _formatDate(String iso) {
    try {
      return DateFormat('MMM d, y').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/admin/tenants/${tenant.id}/staff',
          extra: tenant.name),
      child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.sidebarPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.business_outlined,
                    color: AppColors.sidebarPrimary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tenant.name,
                      style: const TextStyle(
                        color: AppColors.foreground,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            tenant.slug,
                            style: const TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('·',
                            style: TextStyle(
                                color: AppColors.mutedForeground)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            tenant.email,
                            style: const TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (tenant.planName != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color:
                        AppColors.sidebarPrimary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tenant.planName!,
                    style: const TextStyle(
                      color: AppColors.sidebarPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _InfoChip(
                  icon: Icons.location_on_outlined,
                  label: '${tenant.locationCount} locations'),
              const SizedBox(width: 12),
              _InfoChip(
                  icon: Icons.person_outline,
                  label: '${tenant.staffCount} staff'),
              const Spacer(),
              Text(
                'Since ${_formatDate(tenant.createdAt)}',
                style: const TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.mutedForeground),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
                color: AppColors.mutedForeground, fontSize: 12)),
      ],
    );
  }
}

class _CreateTenantDialog extends ConsumerStatefulWidget {
  final VoidCallback onCreated;
  const _CreateTenantDialog({required this.onCreated});

  @override
  ConsumerState<_CreateTenantDialog> createState() =>
      _CreateTenantDialogState();
}

class _CreateTenantDialogState
    extends ConsumerState<_CreateTenantDialog> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameCtrl = TextEditingController();
  final _ownerEmailCtrl = TextEditingController();
  final _ownerFirstNameCtrl = TextEditingController();
  final _ownerLastNameCtrl = TextEditingController();
  final _businessPhoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _locationNameCtrl = TextEditingController(text: 'Main Location');
  final _locationAddressCtrl = TextEditingController();
  bool _loading = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _ownerEmailCtrl.dispose();
    _ownerFirstNameCtrl.dispose();
    _ownerLastNameCtrl.dispose();
    _businessPhoneCtrl.dispose();
    _passwordCtrl.dispose();
    _locationNameCtrl.dispose();
    _locationAddressCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final result = await apiClient.createTenant({
        'businessName': _businessNameCtrl.text.trim(),
        'ownerEmail': _ownerEmailCtrl.text.trim(),
        'ownerFirstName': _ownerFirstNameCtrl.text.trim(),
        'ownerLastName': _ownerLastNameCtrl.text.trim(),
        'businessPhone': _businessPhoneCtrl.text.trim().isEmpty
            ? null
            : _businessPhoneCtrl.text.trim(),
        if (_passwordCtrl.text.trim().isNotEmpty)
          'password': _passwordCtrl.text.trim(),
        'locationName': _locationNameCtrl.text.trim(),
        'locationAddress': _locationAddressCtrl.text.trim(),
      });
      widget.onCreated();
      if (mounted) {
        Navigator.pop(context);
        _showSuccessDialog(context, result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppColors.destructive),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSuccessDialog(BuildContext context, Map<String, dynamic> result) {
    final email = result['ownerEmail']?.toString() ?? '';
    final password = result['temporaryPassword']?.toString() ?? '';
    final bookingUrl = result['bookingUrl']?.toString() ?? '';
    final summary = 'Salon: ${result['tenantName']}\n'
        'Login: $email\n'
        'Password: $password\n'
        'Booking page: $bookingUrl';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Tenant Created',
            style: TextStyle(color: AppColors.foreground)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Save these credentials now — the password is shown only '
                'once. You can keep editing this salon from the tenant list.',
                style: TextStyle(
                    color: AppColors.mutedForeground, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: SelectableText(
                  summary,
                  style: const TextStyle(
                      color: AppColors.foreground,
                      fontSize: 12,
                      fontFamily: 'monospace',
                      height: 1.6),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: summary));
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(
                  content: Text('Credentials copied to clipboard'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            icon: const Icon(Icons.copy_outlined, size: 15),
            label: const Text('Copy'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('Create New Tenant',
          style: TextStyle(color: AppColors.foreground)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Salon Information',
                    style: TextStyle(
                        color: AppColors.mutedForeground, fontSize: 12)),
                const SizedBox(height: 8),
                _DialogField(
                    controller: _businessNameCtrl,
                    label: 'Salon Name',
                    required: true),
                const SizedBox(height: 10),
                _DialogField(
                  controller: _businessPhoneCtrl,
                  label: 'Salon Phone (optional)',
                ),
                const SizedBox(height: 10),
                _DialogField(
                  controller: _locationNameCtrl,
                  label: 'Location Name',
                  required: true,
                ),
                const SizedBox(height: 10),
                _DialogField(
                  controller: _locationAddressCtrl,
                  label: 'Location Address',
                  required: true,
                ),
                const SizedBox(height: 16),
                const Text('Admin Account',
                    style: TextStyle(
                        color: AppColors.mutedForeground, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _DialogField(
                          controller: _ownerFirstNameCtrl,
                          label: 'First Name',
                          required: true),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DialogField(
                          controller: _ownerLastNameCtrl,
                          label: 'Last Name',
                          required: true),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _DialogField(
                  controller: _ownerEmailCtrl,
                  label: 'Admin Email (used to log in)',
                  required: true,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: !_showPassword,
                  style: const TextStyle(color: AppColors.foreground),
                  decoration: InputDecoration(
                    labelText: 'Password (optional)',
                    hintText: 'Leave blank to auto-generate',
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: AppColors.mutedForeground,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return null;
                    return v.length < 8
                        ? 'Password must be at least 8 characters'
                        : null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _create,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Text('Create Tenant'),
        ),
      ],
    );
  }
}

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool required;
  final String? hint;
  final TextInputType? keyboardType;

  const _DialogField({
    required this.controller,
    required this.label,
    this.required = false,
    this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: AppColors.foreground),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
      ),
      validator: required
          ? (v) =>
              (v == null || v.trim().isEmpty) ? '$label is required' : null
          : null,
    );
  }
}
