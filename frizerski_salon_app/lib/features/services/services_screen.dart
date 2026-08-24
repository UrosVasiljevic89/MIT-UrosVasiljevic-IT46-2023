import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/settings_providers.dart';
import '../../core/auth/auth_provider.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/action_icon_button.dart';

final serviceCategoriesProvider = FutureProvider<List<ServiceCategory>>((
  ref,
) async {
  final data = await apiClient.getServiceCategories();
  return data
      .map((e) => ServiceCategory.fromJson(e as Map<String, dynamic>))
      .toList();
});

final servicesProvider = FutureProvider<List<Service>>((ref) async {
  final data = await apiClient.getServices();
  return data.map((e) => Service.fromJson(e as Map<String, dynamic>)).toList();
});

final _servicesStaffProvider = FutureProvider<List<Staff>>((ref) async {
  final data = await apiClient.getStaff();
  return data.map((e) => Staff.fromJson(e as Map<String, dynamic>)).toList();
});

final selectedCategoryProvider = StateProvider<String?>((ref) => null);

class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(serviceCategoriesProvider);
    final servicesAsync = ref.watch(servicesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final currency = ref
        .watch(bookingSettingsProvider)
        .valueOrNull
        ?.defaultCurrency;
    final canEdit = ref.watch(currentUserProvider)?.role == UserRole.ADMIN;

    return AppScaffold(
      title: 'Services',
      actions: [
        if (canEdit) ...[
          ElevatedButton.icon(
            onPressed: () => _showAddCategoryDialog(context, ref),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Category'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: AppColors.foreground,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _showAddServiceDialog(context, ref),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Service'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 700;

          final servicesList = _buildServicesList(
            context,
            ref,
            servicesAsync,
            selectedCategory,
            currency,
            canEdit,
          );

          if (isNarrow) {
            return Column(
              children: [
                SizedBox(
                  height: 52,
                  child: categoriesAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.sidebarPrimary,
                        strokeWidth: 2,
                      ),
                    ),
                    error: (e, _) => const SizedBox.shrink(),
                    data: (categories) => ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      children: [
                        _CategoryChip(
                          label: 'All Services',
                          count: servicesAsync.value?.length ?? 0,
                          selected: selectedCategory == null,
                          onTap: () =>
                              ref
                                      .read(selectedCategoryProvider.notifier)
                                      .state =
                                  null,
                        ),
                        ...categories.map(
                          (c) => _CategoryChip(
                            label: c.name,
                            count: c.serviceCount ?? 0,
                            selected: selectedCategory == c.id,
                            onTap: () =>
                                ref
                                        .read(selectedCategoryProvider.notifier)
                                        .state =
                                    c.id,
                            onDelete: canEdit
                                ? () => _deleteCategory(context, ref, c.id)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(child: servicesList),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              SizedBox(
                width: 200,
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      right: BorderSide(color: AppColors.border, width: 1),
                    ),
                  ),
                  child: categoriesAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.sidebarPrimary,
                      ),
                    ),
                    error: (e, _) => Center(
                      child: Text(
                        e.toString(),
                        style: const TextStyle(
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ),
                    data: (categories) => ListView(
                      padding: const EdgeInsets.all(8),
                      children: [
                        _CategoryTile(
                          label: 'All Services',
                          count: servicesAsync.value?.length ?? 0,
                          selected: selectedCategory == null,
                          onTap: () =>
                              ref
                                      .read(selectedCategoryProvider.notifier)
                                      .state =
                                  null,
                        ),
                        ...categories.map(
                          (c) => _CategoryTile(
                            label: c.name,
                            count: c.serviceCount ?? 0,
                            selected: selectedCategory == c.id,
                            onTap: () =>
                                ref
                                        .read(selectedCategoryProvider.notifier)
                                        .state =
                                    c.id,
                            onDelete: canEdit
                                ? () => _deleteCategory(context, ref, c.id)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Expanded(child: servicesList),
            ],
          );
        },
      ),
    );
  }

  Widget _buildServicesList(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Service>> servicesAsync,
    String? selectedCategory,
    String? currency,
    bool canEdit,
  ) {
    return servicesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.sidebarPrimary),
      ),
      error: (e, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              e.toString(),
              style: const TextStyle(color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.invalidate(servicesProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (services) {
        final filtered = selectedCategory == null
            ? services
            : services.where((s) => s.categoryId == selectedCategory).toList();
        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.content_cut_outlined,
                  color: AppColors.mutedForeground,
                  size: 48,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No services in this category',
                  style: TextStyle(color: AppColors.mutedForeground),
                ),
                if (canEdit) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddServiceDialog(context, ref),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Service'),
                  ),
                ],
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (ctx, i) => _ServiceCard(
            service: filtered[i],
            currency: currency,
            canEdit: canEdit,
            onEdit: () => _showEditServiceDialog(context, ref, filtered[i]),
            onDelete: () => _deleteService(context, ref, filtered[i].id),
          ),
        );
      },
    );
  }

  void _showAddCategoryDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => _CategoryDialog(
        onSaved: () {
          ref.invalidate(serviceCategoriesProvider);
        },
      ),
    );
  }

  void _showAddServiceDialog(BuildContext context, WidgetRef ref) {
    final categories = ref.read(serviceCategoriesProvider).value ?? [];
    showDialog(
      context: context,
      builder: (_) => _ServiceDialog(
        categories: categories,
        onSaved: () => ref.invalidate(servicesProvider),
      ),
    );
  }

  void _showEditServiceDialog(
    BuildContext context,
    WidgetRef ref,
    Service service,
  ) {
    final categories = ref.read(serviceCategoriesProvider).value ?? [];
    showDialog(
      context: context,
      builder: (_) => _ServiceDialog(
        categories: categories,
        service: service,
        onSaved: () => ref.invalidate(servicesProvider),
      ),
    );
  }

  Future<void> _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text(
          'Delete Category',
          style: TextStyle(color: AppColors.foreground),
        ),
        content: const Text(
          'Are you sure you want to delete this category?',
          style: TextStyle(color: AppColors.mutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructive,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await apiClient.deleteServiceCategory(id);
        ref.invalidate(serviceCategoriesProvider);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppColors.destructive,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteService(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text(
          'Delete Service',
          style: TextStyle(color: AppColors.foreground),
        ),
        content: const Text(
          'Are you sure you want to delete this service?',
          style: TextStyle(color: AppColors.mutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructive,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await apiClient.deleteService(id);
        ref.invalidate(servicesProvider);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppColors.destructive,
            ),
          );
        }
      }
    }
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _CategoryChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.sidebarPrimary.withValues(alpha: 0.15)
                : AppColors.secondary,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.sidebarPrimary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.sidebarPrimary
                      : AppColors.foreground,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: const TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(
                    Icons.close,
                    size: 14,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _CategoryTile({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.sidebarPrimary.withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.sidebarPrimary
                      : AppColors.foreground,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                ),
              ),
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              ActionIconButton(
                icon: Icons.delete_outline,
                color: AppColors.destructive,
                tooltip: 'Delete category',
                size: 13,
                onPressed: onDelete!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final Service service;
  final String? currency;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ServiceCard({
    required this.service,
    required this.currency,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.sidebarPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.content_cut_outlined,
              color: AppColors.sidebarPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        service.name,
                        style: const TextStyle(
                          color: AppColors.foreground,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!service.active)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mutedForeground.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Inactive',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
                if (service.description?.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      service.description!,
                      style: const TextStyle(
                        color: AppColors.mutedForeground,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 12,
                        color: AppColors.mutedForeground,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${service.duration} min',
                        style: const TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                      ),
                      if (service.categoryName != null) ...[
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.folder_outlined,
                          size: 12,
                          color: AppColors.mutedForeground,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          service.categoryName!,
                          style: const TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatPrice(currency, service.price),
                style: const TextStyle(
                  color: AppColors.foreground,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              if (canEdit) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    ActionIconButton(
                      icon: Icons.edit_outlined,
                      color: AppColors.sidebarPrimary,
                      tooltip: 'Edit',
                      onPressed: onEdit,
                    ),
                    const SizedBox(width: 6),
                    ActionIconButton(
                      icon: Icons.delete_outline,
                      color: AppColors.destructive,
                      tooltip: 'Delete',
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _CategoryDialog({required this.onSaved});

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      await apiClient.createServiceCategory({
        'name': _nameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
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
      title: const Text(
        'Add Category',
        style: TextStyle(color: AppColors.foreground),
      ),
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameCtrl,
              style: const TextStyle(color: AppColors.foreground),
              decoration: const InputDecoration(labelText: 'Name *'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              style: const TextStyle(color: AppColors.foreground),
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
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
          onPressed: _loading ? null : _save,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}

class _ServiceDialog extends ConsumerStatefulWidget {
  final List<ServiceCategory> categories;
  final Service? service;
  final VoidCallback onSaved;

  const _ServiceDialog({
    required this.categories,
    this.service,
    required this.onSaved,
  });

  @override
  ConsumerState<_ServiceDialog> createState() => _ServiceDialogState();
}

class _ServiceDialogState extends ConsumerState<_ServiceDialog> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  String? _selectedCategoryId;
  bool _active = true;
  bool _loading = false;
  Set<String> _eligibleStaff = {};

  @override
  void initState() {
    super.initState();
    if (widget.service != null) {
      final s = widget.service!;
      _nameCtrl.text = s.name;
      _descCtrl.text = s.description ?? '';
      _priceCtrl.text = s.price.toString();
      _durationCtrl.text = s.duration.toString();
      _selectedCategoryId = s.categoryId;
      _active = s.active;
      _eligibleStaff = s.eligibleStaff.toSet();
    } else {
      _durationCtrl.text = '30';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    final data = {
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'price': double.tryParse(_priceCtrl.text) ?? 0,
      'duration': int.tryParse(_durationCtrl.text) ?? 30,
      'categoryId': _selectedCategoryId,
      'active': _active,
      'eligibleStaff': _eligibleStaff.toList(),
    };
    try {
      if (widget.service != null) {
        await apiClient.updateService(widget.service!.id, data);
      } else {
        await apiClient.createService(data);
      }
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
    final staffAsync = ref.watch(_servicesStaffProvider);

    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        widget.service == null ? 'Add Service' : 'Edit Service',
        style: const TextStyle(color: AppColors.foreground),
      ),
      content: SizedBox(
        width: 440,
        height: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                style: const TextStyle(color: AppColors.foreground),
                decoration: const InputDecoration(labelText: 'Name *'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                style: const TextStyle(color: AppColors.foreground),
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.foreground),
                      decoration: const InputDecoration(
                        labelText: 'Price (\$)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _durationCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.foreground),
                      decoration: const InputDecoration(
                        labelText: 'Duration (min)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                dropdownColor: AppColors.card,
                style: const TextStyle(color: AppColors.foreground),
                items: [
                  const DropdownMenuItem(value: null, child: Text('None')),
                  ...widget.categories.map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ),
                ],
                onChanged: (v) => setState(() => _selectedCategoryId = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Switch(
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Active',
                    style: TextStyle(color: AppColors.foreground),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Eligible Staff',
                style: TextStyle(
                  color: AppColors.foreground,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              staffAsync.when(
                loading: () => const SizedBox(
                  height: 40,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.sidebarPrimary,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                error: (e, _) => Text(
                  'Error loading staff: $e',
                  style: const TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
                data: (staff) => staff.isEmpty
                    ? const Text(
                        'No staff available',
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                      )
                    : Column(
                        children: staff.map((s) {
                          final checked = _eligibleStaff.contains(s.id);
                          return InkWell(
                            onTap: () => setState(() {
                              if (checked) {
                                _eligibleStaff.remove(s.id);
                              } else {
                                _eligibleStaff.add(s.id);
                              }
                            }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: checked,
                                    onChanged: (v) => setState(() {
                                      if (v == true) {
                                        _eligibleStaff.add(s.id);
                                      } else {
                                        _eligibleStaff.remove(s.id);
                                      }
                                    }),
                                    activeColor: AppColors.sidebarPrimary,
                                    side: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  Text(
                                    s.name,
                                    style: const TextStyle(
                                      color: AppColors.foreground,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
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
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.service == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
