import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/settings_providers.dart';
import '../../core/auth/auth_provider.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/app_sidebar.dart';
import '../../shared/widgets/embed_code_dialog.dart';

const _kCountryCodes = [
  (flag: '🇷🇸', code: '+381', name: 'Serbia'),
  (flag: '🇭🇷', code: '+385', name: 'Croatia'),
  (flag: '🇧🇦', code: '+387', name: 'Bosnia'),
  (flag: '🇸🇮', code: '+386', name: 'Slovenia'),
  (flag: '🇲🇪', code: '+382', name: 'Montenegro'),
  (flag: '🇲🇰', code: '+389', name: 'N. Macedonia'),
  (flag: '🇩🇪', code: '+49', name: 'Germany'),
  (flag: '🇦🇹', code: '+43', name: 'Austria'),
  (flag: '🇬🇧', code: '+44', name: 'UK'),
  (flag: '🇫🇷', code: '+33', name: 'France'),
  (flag: '🇮🇹', code: '+39', name: 'Italy'),
  (flag: '🇺🇸', code: '+1', name: 'USA'),
];

final settingsStaffProvider = FutureProvider<List<Staff>>((ref) async {
  final data = await apiClient.getStaff();
  return data.map((e) => Staff.fromJson(e as Map<String, dynamic>)).toList();
});

final _settingsServicesProvider = FutureProvider<List<Service>>((ref) async {
  final data = await apiClient.getServices();
  return data
      .map((e) => Service.fromJson(e as Map<String, dynamic>))
      .toList();
});

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Settings',
      child: Column(
        children: [
          Container(
            color: AppColors.sidebar,
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'My Account'),
                Tab(text: 'Branding'),
                Tab(text: 'Booking'),
                Tab(text: 'Working Hours'),
                Tab(text: 'Staff'),
              ],
              isScrollable: true,
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _MyAccountTab(),
                _BrandingTab(),
                _BookingTab(),
                _WorkingHoursTab(),
                _StaffTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MyAccountTab extends ConsumerStatefulWidget {
  const _MyAccountTab();

  @override
  ConsumerState<_MyAccountTab> createState() => _MyAccountTabState();
}

class _MyAccountTabState extends ConsumerState<_MyAccountTab> {
  String? _avatarLocalPath;
  bool _uploading = false;

  Future<void> _pickAndUploadAvatar() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;
    final path = result.files.single.path!;
    setState(() {
      _avatarLocalPath = path;
      _uploading = true;
    });
    try {
      await apiClient.uploadMyAvatar(
        path,
        path.split(RegExp(r'[/\\]')).last,
      );
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Profile photo updated'),
              backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Upload failed: $e'),
              backgroundColor: AppColors.destructive),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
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
              'My Account',
              style: TextStyle(
                  color: AppColors.foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor:
                          AppColors.sidebarPrimary.withValues(alpha: 0.15),
                      backgroundImage: _avatarLocalPath != null
                          ? FileImage(File(_avatarLocalPath!))
                          : (user?.avatar != null && user!.avatar!.isNotEmpty)
                              ? NetworkImage(fixMediaUrl(user.avatar!)) as ImageProvider
                              : null,
                      child: (_avatarLocalPath == null &&
                              (user?.avatar == null ||
                                  user!.avatar!.isEmpty))
                          ? Text(
                              user?.name.isNotEmpty ?? false
                                  ? user!.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: AppColors.sidebarPrimary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold),
                            )
                          : null,
                    ),
                    if (_uploading)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? '',
                          style: const TextStyle(
                              color: AppColors.foreground,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(user?.email ?? '',
                          style: const TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 12)),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _uploading ? null : _pickAndUploadAvatar,
                        icon: const Icon(Icons.upload_outlined, size: 16),
                        label: const Text('Change Photo'),
                      ),
                    ],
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

class _BrandingTab extends ConsumerStatefulWidget {
  const _BrandingTab();

  @override
  ConsumerState<_BrandingTab> createState() => _BrandingTabState();
}

class _BrandingTabState extends ConsumerState<_BrandingTab> {
  final _tenantNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _showStaffPhotos = true;
  bool _showPrices = true;
  bool _allowNotes = true;
  bool _loaded = false;
  bool _saving = false;
  String? _currentLogoUrl;
  String? _logoLocalPath;

  @override
  void dispose() {
    _tenantNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _loadFromBranding(TenantBranding b) {
    if (_loaded) return;
    _loaded = true;
    _tenantNameCtrl.text = b.tenantName ?? '';
    _phoneCtrl.text = b.tenantPhone ?? '';
    _emailCtrl.text = b.tenantEmail ?? '';
    _titleCtrl.text = b.bookingPageTitle ?? '';
    _descCtrl.text = b.bookingPageDescription ?? '';
    _currentLogoUrl = b.logoUrl;
    _showStaffPhotos = b.showStaffPhotos;
    _showPrices = b.showPrices;
    _allowNotes = b.allowNotes;
  }

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result != null && result.files.single.path != null) {
      setState(() => _logoLocalPath = result.files.single.path);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {

      if (_logoLocalPath != null) {
        try {
          final fileName = _logoLocalPath!.split(RegExp(r'[/\\]')).last;
          final uploadResult =
              await apiClient.uploadLogo(_logoLocalPath!, fileName);
          _currentLogoUrl = uploadResult['logoUrl']?.toString();
          setState(() => _logoLocalPath = null);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Logo upload failed, other settings will still be saved'),
                backgroundColor: AppColors.warning,
              ),
            );
          }
        }
      }
      await apiClient.updateBranding({
        'tenantName': _tenantNameCtrl.text.trim(),
        'tenantPhone': _phoneCtrl.text.trim(),
        'tenantEmail': _emailCtrl.text.trim(),
        'bookingPageTitle': _titleCtrl.text.trim(),
        'bookingPageDescription': _descCtrl.text.trim(),
        if (_currentLogoUrl != null) 'logoUrl': _currentLogoUrl,
        'showStaffPhotos': _showStaffPhotos,
        'showPrices': _showPrices,
        'allowNotes': _allowNotes,
      });
      ref.invalidate(brandingProvider);
      ref.invalidate(sidebarLogoProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Branding saved'),
              backgroundColor: AppColors.success),
        );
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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brandingAsync = ref.watch(brandingProvider);

    return brandingAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.mutedForeground))),
      data: (branding) {
        _loadFromBranding(branding);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              _SettingsCard(
                title: 'Salon Information',
                icon: Icons.business_outlined,
                children: [
                  _Field(controller: _tenantNameCtrl, label: 'Salon Name'),
                  const SizedBox(height: 12),
                  _PhoneField(controller: _phoneCtrl, label: 'Phone'),
                  const SizedBox(height: 12),
                  _Field(
                      controller: _emailCtrl,
                      label: 'Email',
                      keyboardType: TextInputType.emailAddress),
                ],
              ),
              const SizedBox(height: 16),

              _SettingsCard(
                title: 'Booking Page',
                icon: Icons.web_outlined,
                children: [
                  _Field(controller: _titleCtrl, label: 'Page Title'),
                  const SizedBox(height: 12),
                  _Field(controller: _descCtrl, label: 'Description', maxLines: 3),
                  const SizedBox(height: 16),
                  _LogoPickerRow(
                    currentLogoUrl: _currentLogoUrl,
                    localPath: _logoLocalPath,
                    onPick: _pickLogo,
                    onClear: () => setState(() {
                      _logoLocalPath = null;
                      _currentLogoUrl = null;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (branding.bookingUrl != null && branding.bookingUrl!.isNotEmpty)
                _EmbedCodeCard(
                  bookingUrl: branding.bookingUrl!,
                  slug: branding.slug ?? 'salon',
                ),
              if (branding.bookingUrl != null && branding.bookingUrl!.isNotEmpty)
                const SizedBox(height: 16),

              _SettingsCard(
                title: 'Display Options',
                icon: Icons.tune_outlined,
                children: [
                  _SwitchRow(
                    label: 'Show Staff Photos',
                    subtitle: 'Display staff profile photos on booking page',
                    value: _showStaffPhotos,
                    onChanged: (v) => setState(() => _showStaffPhotos = v),
                  ),
                  _SwitchRow(
                    label: 'Show Prices',
                    subtitle: 'Display service prices on booking page',
                    value: _showPrices,
                    onChanged: (v) => setState(() => _showPrices = v),
                  ),
                  _SwitchRow(
                    label: 'Allow Notes',
                    subtitle: 'Let clients add notes when booking',
                    value: _allowNotes,
                    onChanged: (v) => setState(() => _allowNotes = v),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Save Branding'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BookingTab extends ConsumerStatefulWidget {
  const _BookingTab();

  @override
  ConsumerState<_BookingTab> createState() => _BookingTabState();
}

class _BookingTabState extends ConsumerState<_BookingTab> {
  bool _autoConfirm = false;
  int _maxDaysAhead = 30;
  int _slotInterval = 30;
  String _currency = 'USD';
  bool _loaded = false;
  bool _saving = false;

  void _loadFromSettings(BookingSettings s) {
    if (_loaded) return;
    _loaded = true;
    _autoConfirm = s.autoConfirmBookings;
    _maxDaysAhead = s.maxBookingDaysAhead;
    _slotInterval = s.bookingSlotIntervalMinutes;
    _currency = s.defaultCurrency ?? 'USD';
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await apiClient.updateBookingSettings({
        'autoConfirmBookings': _autoConfirm,
        'maxBookingDaysAhead': _maxDaysAhead,
        'bookingSlotIntervalMinutes': _slotInterval,
        'defaultCurrency': _currency,
      });
      ref.invalidate(bookingSettingsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Settings saved'),
              backgroundColor: AppColors.success),
        );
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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(bookingSettingsProvider);

    return settingsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.mutedForeground))),
      data: (settings) {
        _loadFromSettings(settings);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle('Booking Configuration'),
              const SizedBox(height: 16),
              _SwitchRow(
                label: 'Auto-Confirm Bookings',
                subtitle:
                    'Automatically confirm new bookings without review',
                value: _autoConfirm,
                onChanged: (v) => setState(() => _autoConfirm = v),
              ),
              const SizedBox(height: 16),
              _NumberPicker(
                label: 'Max Booking Days Ahead',
                subtitle:
                    'How many days in advance clients can book',
                value: _maxDaysAhead,
                min: 1,
                max: 365,
                onChanged: (v) => setState(() => _maxDaysAhead = v),
              ),
              const SizedBox(height: 16),
              _DropdownSetting<int>(
                label: 'Booking Slot Interval',
                subtitle: 'Time slot intervals for booking',
                value: _slotInterval,
                items: const [
                  (15, '15 minutes'),
                  (30, '30 minutes'),
                  (45, '45 minutes'),
                  (60, '60 minutes'),
                ],
                onChanged: (v) => setState(() => _slotInterval = v),
              ),
              const SizedBox(height: 16),
              _DropdownSetting<String>(
                label: 'Default Currency',
                subtitle: 'Currency used for pricing',
                value: _currency,
                items: const [
                  ('USD', 'USD - US Dollar'),
                  ('EUR', 'EUR - Euro'),
                  ('GBP', 'GBP - British Pound'),
                  ('RSD', 'RSD - Serbian Dinar'),
                ],
                onChanged: (v) => setState(() => _currency = v),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Save Settings'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WorkingHoursTab extends ConsumerStatefulWidget {
  const _WorkingHoursTab();

  @override
  ConsumerState<_WorkingHoursTab> createState() => _WorkingHoursTabState();
}

class _WorkingHoursTabState extends ConsumerState<_WorkingHoursTab> {
  String? _selectedStaffId;

  @override
  Widget build(BuildContext context) {
    final staffAsync = ref.watch(settingsStaffProvider);

    return staffAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.mutedForeground))),
      data: (staff) {
        if (staff.isEmpty) {
          return const Center(
            child: Text('No staff members',
                style: TextStyle(color: AppColors.mutedForeground)),
          );
        }
        _selectedStaffId ??= staff.first.id;

        return LayoutBuilder(builder: (ctx, box) {
          final wide = box.maxWidth >= 700;

          if (!wide) {

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    itemCount: staff.length,
                    itemBuilder: (ctx, i) {
                      final s = staff[i];
                      final selected = _selectedStaffId == s.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedStaffId = s.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.sidebarPrimary
                                      .withValues(alpha: 0.15)
                                  : AppColors.secondary,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? AppColors.sidebarPrimary
                                    : AppColors.border,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              s.displayName ?? s.name,
                              style: TextStyle(
                                color: selected
                                    ? AppColors.sidebarPrimary
                                    : AppColors.foreground,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(color: AppColors.border, height: 1),
                Expanded(
                  child: _selectedStaffId != null
                      ? _WorkingHoursEditor(staffId: _selectedStaffId!)
                      : const SizedBox.shrink(),
                ),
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
                        right: BorderSide(
                            color: AppColors.border, width: 1)),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(8),
                    children: staff.map((s) {
                      final selected = _selectedStaffId == s.id;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedStaffId = s.id),
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.sidebarPrimary.withOpacity(0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s.displayName ?? s.name,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.sidebarPrimary
                                  : AppColors.foreground,
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              Expanded(
                child: _selectedStaffId != null
                    ? _WorkingHoursEditor(staffId: _selectedStaffId!)
                    : const SizedBox.shrink(),
              ),
            ],
          );
        });
      },
    );
  }
}

class _WorkingHoursEditor extends ConsumerStatefulWidget {
  final String staffId;
  const _WorkingHoursEditor({required this.staffId});

  @override
  ConsumerState<_WorkingHoursEditor> createState() =>
      _WorkingHoursEditorState();
}

class _WorkingHoursEditorState extends ConsumerState<_WorkingHoursEditor> {
  List<WorkingHoursDto>? _hours;
  bool _loading = true;
  bool _saving = false;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _loadHours();
  }

  @override
  void didUpdateWidget(covariant _WorkingHoursEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.staffId != widget.staffId) {
      setState(() {
        _hours = null;
        _loading = true;
      });
      _loadHours();
    }
  }

  Future<void> _loadHours() async {
    try {
      final data = await apiClient.getWorkingHours(widget.staffId);
      final loaded = data
          .map((e) => WorkingHoursDto.fromJson(e as Map<String, dynamic>))
          .toList();

      final result = List.generate(7, (i) {
        final existing = loaded.where((h) => h.dayOfWeek == i).firstOrNull;
        return existing ??
            WorkingHoursDto(
              id: '',
              locationId: '',
              staffId: widget.staffId,
              dayOfWeek: i,
              startTime: '09:00',
              endTime: '18:00',
              active: i < 5,
            );
      });
      if (mounted) {
        setState(() {
          _hours = result;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleDay(int day, bool active) {
    setState(() {
      _hours = _hours!.map((h) {
        if (h.dayOfWeek == day) {
          return WorkingHoursDto(
            id: h.id,
            locationId: h.locationId,
            staffId: h.staffId,
            dayOfWeek: h.dayOfWeek,
            startTime: h.startTime,
            endTime: h.endTime,
            active: active,
          );
        }
        return h;
      }).toList();
    });
  }

  void _updateTime(int day, String field, String time) {
    setState(() {
      _hours = _hours!.map((h) {
        if (h.dayOfWeek == day) {
          return WorkingHoursDto(
            id: h.id,
            locationId: h.locationId,
            staffId: h.staffId,
            dayOfWeek: h.dayOfWeek,
            startTime: field == 'start' ? time : h.startTime,
            endTime: field == 'end' ? time : h.endTime,
            active: h.active,
          );
        }
        return h;
      }).toList();
    });
  }

  Future<void> _save() async {
    if (_hours == null) return;
    setState(() => _saving = true);
    try {
      await apiClient.updateWorkingHours(
        widget.staffId,
        _hours!.map((h) => h.toJson()).toList(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Working hours saved'),
              backgroundColor: AppColors.success),
        );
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
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickTime(int day, String field) async {
    final hour = _hours!
        .firstWhere((h) => h.dayOfWeek == day);
    final currentTime =
        field == 'start' ? hour.startTime : hour.endTime;
    final parts = currentTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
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
    if (picked != null) {
      final time =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      _updateTime(day, field, time);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child:
              CircularProgressIndicator(color: AppColors.sidebarPrimary));
    }
    if (_hours == null) {
      return const Center(
          child: Text('Failed to load working hours',
              style: TextStyle(color: AppColors.mutedForeground)));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle('Working Hours'),
          const SizedBox(height: 16),
          ..._hours!.map((h) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _days[h.dayOfWeek],
                          style: TextStyle(
                            color: h.active
                                ? AppColors.foreground
                                : AppColors.mutedForeground,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Switch(
                        value: h.active,
                        onChanged: (v) => _toggleDay(h.dayOfWeek, v),
                      ),
                    ],
                  ),
                  if (h.active)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _pickTime(h.dayOfWeek, 'start'),
                            child: _TimeBox(time: h.startTime),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('-',
                                style: TextStyle(
                                    color: AppColors.mutedForeground)),
                          ),
                          GestureDetector(
                            onTap: () => _pickTime(h.dayOfWeek, 'end'),
                            child: _TimeBox(time: h.endTime),
                          ),
                        ],
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text('Closed',
                          style: TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 13)),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Save Working Hours'),
          ),
        ],
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String time;
  const _TimeBox({required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(time,
          style: const TextStyle(color: AppColors.foreground, fontSize: 13)),
    );
  }
}

class _StaffTab extends ConsumerWidget {
  const _StaffTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffAsync = ref.watch(settingsStaffProvider);

    return staffAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.sidebarPrimary)),
      error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.mutedForeground))),
      data: (staff) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${staff.length} Staff Members',
                    style: const TextStyle(
                        color: AppColors.mutedForeground, fontSize: 13)),
                ElevatedButton.icon(
                  onPressed: () =>
                      _showStaffDialog(context, ref, null),
                  icon: const Icon(Icons.person_add_outlined, size: 16),
                  label: const Text('Add Staff'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: staff.isEmpty
                ? const Center(
                    child: Text('No staff members',
                        style: TextStyle(
                            color: AppColors.mutedForeground)))
                : ListView.builder(
                    padding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: staff.length,
                    itemBuilder: (ctx, i) => _StaffCard(
                      staff: staff[i],
                      onEdit: () => _showStaffDialog(
                          context, ref, staff[i]),
                      onDelete: () =>
                          _deleteStaff(context, ref, staff[i].id),
                      onPrices: () =>
                          _showPricesDialog(context, staff[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showStaffDialog(
      BuildContext context, WidgetRef ref, Staff? staff) {
    showDialog(
      context: context,
      builder: (_) => _StaffDialog(
        staff: staff,
        onSaved: () => ref.invalidate(settingsStaffProvider),
      ),
    );
  }

  void _showPricesDialog(BuildContext context, Staff staff) {
    showDialog(
      context: context,
      builder: (_) => _StaffPricesDialog(staff: staff),
    );
  }

  Future<void> _deleteStaff(
      BuildContext context, WidgetRef ref, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Delete Staff Member',
            style: TextStyle(color: AppColors.foreground)),
        content: const Text(
            'Are you sure you want to delete this staff member?',
            style: TextStyle(color: AppColors.mutedForeground)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.destructive),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await apiClient.deleteStaff(id);
        ref.invalidate(settingsStaffProvider);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Error: $e'),
                backgroundColor: AppColors.destructive),
          );
        }
      }
    }
  }
}

class _StaffCard extends StatelessWidget {
  final Staff staff;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPrices;
  const _StaffCard(
      {required this.staff,
      required this.onEdit,
      required this.onDelete,
      required this.onPrices});

  @override
  Widget build(BuildContext context) {
    Color avatarColor = AppColors.sidebarPrimary;
    if (staff.color != null) {
      try {
        avatarColor =
            Color(int.parse(staff.color!.replaceAll('#', '0xFF')));
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
                radius: 22,
                backgroundColor: avatarColor.withValues(alpha: 0.2),
                backgroundImage:
                    (staff.avatar != null && staff.avatar!.isNotEmpty)
                        ? NetworkImage(fixMediaUrl(staff.avatar!))
                        : null,
                child: (staff.avatar == null || staff.avatar!.isEmpty)
                    ? Text(
                        staff.name.isNotEmpty
                            ? staff.name[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: avatarColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staff.displayName ?? staff.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.foreground,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(staff.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.mutedForeground, fontSize: 12)),
                  ],
                ),
              ),
              if (staff.color != null) ...[
                const SizedBox(width: 8),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: avatarColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(staff.role,
                    style: const TextStyle(
                        color: AppColors.mutedForeground,
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
              ),
              const Spacer(),
              IconButton(
                onPressed: onPrices,
                icon: const Icon(Icons.attach_money,
                    size: 18, color: AppColors.mutedForeground),
                tooltip: 'Service Prices',
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined,
                    size: 18, color: AppColors.mutedForeground),
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: AppColors.destructive),
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StaffDialog extends ConsumerStatefulWidget {
  final Staff? staff;
  final VoidCallback onSaved;
  const _StaffDialog({this.staff, required this.onSaved});

  @override
  ConsumerState<_StaffDialog> createState() => _StaffDialogState();
}

class _StaffDialogState extends ConsumerState<_StaffDialog> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _role = 'STAFF';
  String _selectedColor = '#3B82F6';
  String? _currentAvatarUrl;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.staff != null) {
      final s = widget.staff!;
      _firstNameCtrl.text = s.firstName;
      _lastNameCtrl.text = s.lastName;
      _emailCtrl.text = s.email;
      _phoneCtrl.text = s.phone;
      _selectedColor = s.color ?? '#3B82F6';
      _currentAvatarUrl = s.avatar;
      _role = s.role;
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _openColorPicker() async {
    final picked = await showDialog<String>(
      context: context,
      builder: (_) => _ColorPickerDialog(initialColor: _selectedColor),
    );
    if (picked != null && mounted) {
      setState(() => _selectedColor = picked);
    }
  }

  Future<void> _save() async {
    if (_firstNameCtrl.text.trim().isEmpty ||
        _emailCtrl.text.trim().isEmpty) return;
    if (widget.staff == null && _passwordCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password is required'),
            backgroundColor: AppColors.destructive),
      );
      return;
    }
    setState(() => _loading = true);
    final data = <String, dynamic>{
      'firstName': _firstNameCtrl.text.trim(),
      'lastName': _lastNameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'role': _role,
      'color': _selectedColor,
    };
    if (widget.staff == null) {
      data['password'] = _passwordCtrl.text.trim();
    }
    try {
      if (widget.staff != null) {
        await apiClient.updateStaff(widget.staff!.id, data);
      } else {
        await apiClient.createStaff(data);
      }
      widget.onSaved();
      if (mounted) Navigator.pop(context);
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

  Color _hexToColor(String hex) {
    try {
      return Color(int.parse(hex.replaceAll('#', '0xFF')));
    } catch (_) {
      return AppColors.sidebarPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.staff == null;
    final accentColor = _hexToColor(_selectedColor);

    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        isNew ? 'Add Staff Member' : 'Edit Staff Member',
        style: const TextStyle(color: AppColors.foreground),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: accentColor.withValues(alpha: 0.15),
                  backgroundImage: (_currentAvatarUrl != null &&
                          _currentAvatarUrl!.isNotEmpty)
                      ? NetworkImage(fixMediaUrl(_currentAvatarUrl!)) as ImageProvider
                      : null,
                  child: (_currentAvatarUrl == null ||
                          _currentAvatarUrl!.isEmpty)
                      ? Text(
                          _firstNameCtrl.text.isNotEmpty
                              ? _firstNameCtrl.text[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                              color: accentColor,
                              fontSize: 32,
                              fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                      child: _Field(
                          controller: _firstNameCtrl,
                          label: 'First Name *')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _Field(
                          controller: _lastNameCtrl, label: 'Last Name')),
                ],
              ),
              const SizedBox(height: 12),
              _Field(
                  controller: _emailCtrl,
                  label: 'Email *',
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              _PhoneField(controller: _phoneCtrl, label: 'Phone'),
              if (isNew) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  style: const TextStyle(color: AppColors.foreground),
                  decoration:
                      const InputDecoration(labelText: 'Password *'),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _role,
                dropdownColor: AppColors.card,
                style: const TextStyle(color: AppColors.foreground),
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
                  DropdownMenuItem(
                      value: 'RECEPTION', child: Text('Reception')),
                  DropdownMenuItem(value: 'STAFF', child: Text('Staff')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _role = v);
                },
              ),
              const SizedBox(height: 12),

              GestureDetector(
                onTap: _openColorPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Calendar Color',
                                style: TextStyle(
                                    color: AppColors.mutedForeground,
                                    fontSize: 11)),
                            Text(_selectedColor,
                                style: const TextStyle(
                                    color: AppColors.foreground,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      const Icon(Icons.palette_outlined,
                          size: 18, color: AppColors.mutedForeground),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _save,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : Text(isNew ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

class _StaffPricesDialog extends ConsumerStatefulWidget {
  final Staff staff;
  const _StaffPricesDialog({required this.staff});

  @override
  ConsumerState<_StaffPricesDialog> createState() =>
      _StaffPricesDialogState();
}

class _StaffPricesDialogState extends ConsumerState<_StaffPricesDialog> {
  final Map<String, TextEditingController> _controllers = {};
  bool _loading = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(Service service) {
    return _controllers.putIfAbsent(service.id, () {
      final override = widget.staff.servicePrices[service.id];
      return TextEditingController(
        text: override != null
            ? override.toStringAsFixed(2)
            : service.price.toStringAsFixed(2),
      );
    });
  }

  Future<void> _save(List<Service> services) async {
    setState(() => _loading = true);
    final prices = services.map((s) {
      final val = double.tryParse(_controllers[s.id]?.text ?? '') ?? s.price;
      return {'serviceId': s.id, 'price': val};
    }).toList();
    try {
      await apiClient.updateStaffServicePrices(widget.staff.id, prices);
      ref.invalidate(settingsStaffProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Prices updated'),
              backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(_settingsServicesProvider);
    final currency =
        ref.watch(bookingSettingsProvider).valueOrNull?.defaultCurrency;

    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(
        'Service Prices — ${widget.staff.name}',
        style: const TextStyle(color: AppColors.foreground),
      ),
      content: SizedBox(
        width: 420,
        height: 400,
        child: servicesAsync.when(
          loading: () => const Center(
              child:
                  CircularProgressIndicator(color: AppColors.sidebarPrimary)),
          error: (e, _) => Center(
              child: Text(e.toString(),
                  style: const TextStyle(color: AppColors.mutedForeground))),
          data: (services) {
            if (services.isEmpty) {
              return const Center(
                  child: Text('No services available',
                      style:
                          TextStyle(color: AppColors.mutedForeground)));
            }
            return ListView(
              children: services.map((s) {
                final ctrl = _ctrlFor(s);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name,
                                style: const TextStyle(
                                    color: AppColors.foreground,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                            Text(
                                'Default: ${formatPrice(currency, s.price)}',
                                style: const TextStyle(
                                    color: AppColors.mutedForeground,
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 90,
                        child: TextFormField(
                          controller: ctrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                              color: AppColors.foreground, fontSize: 13),
                          decoration: InputDecoration(
                            prefixText: currency == 'RSD'
                                ? null
                                : currencySymbol(currency),
                            suffixText: currency == 'RSD' ? 'RSD' : null,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading
              ? null
              : () {
                  final services =
                      ref.read(_settingsServicesProvider).value ?? [];
                  _save(services);
                },
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Text('Save Prices'),
        ),
      ],
    );
  }
}

class _LogoPickerRow extends StatelessWidget {
  final String? currentLogoUrl;
  final String? localPath;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _LogoPickerRow({
    required this.currentLogoUrl,
    required this.localPath,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider? preview;
    if (localPath != null) {
      preview = FileImage(File(localPath!));
    } else if (currentLogoUrl != null && currentLogoUrl!.isNotEmpty) {
      preview = NetworkImage(fixMediaUrl(currentLogoUrl!));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Salon Logo',
          style: TextStyle(
              color: AppColors.mutedForeground,
              fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
                image: preview != null
                    ? DecorationImage(image: preview, fit: BoxFit.contain)
                    : null,
              ),
              child: preview == null
                  ? const Icon(Icons.image_outlined,
                      color: AppColors.mutedForeground, size: 32)
                  : null,
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ElevatedButton.icon(
                  onPressed: onPick,
                  icon: const Icon(Icons.upload_outlined, size: 16),
                  label: Text(preview != null ? 'Change Logo' : 'Upload Logo'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                  ),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: onClear,
                    child: const Text('Remove Logo',
                        style:
                            TextStyle(color: AppColors.destructive, fontSize: 12)),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Preporuceno: PNG/JPG, 200x200 px, max 2 MB',
          style: TextStyle(color: AppColors.mutedForeground, fontSize: 11),
        ),
        if (localPath != null)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Novi logo izabran - bice uploadovan pri cuvanju',
              style: TextStyle(color: AppColors.sidebarPrimary, fontSize: 11),
            ),
          ),
      ],
    );
  }
}

class _EmbedCodeCard extends StatelessWidget {
  final String bookingUrl;
  final String slug;

  const _EmbedCodeCard({required this.bookingUrl, required this.slug});

  @override
  Widget build(BuildContext context) {
    final code = buildEmbedCode(bookingUrl, slug);
    return _SettingsCard(
      title: 'Embed Code',
      icon: Icons.code_outlined,
      children: [
        const Text(
          'Paste this snippet into any widget/HTML block on your website '
          '(Wix, WordPress, Squarespace, etc.) to let visitors book an '
          'appointment or check an existing one by email or phone — no '
          'login required.',
          style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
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
            code,
            style: const TextStyle(
              color: AppColors.mutedForeground,
              fontSize: 11,
              fontFamily: 'monospace',
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Embed code copied to clipboard'),
                backgroundColor: AppColors.success,
              ),
            );
          },
          icon: const Icon(Icons.copy_outlined, size: 15),
          label: const Text('Copy Embed Code'),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SettingsCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.sidebarPrimary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.border, height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneField extends StatefulWidget {
  final TextEditingController controller;
  final String label;

  const _PhoneField({required this.controller, required this.label});

  @override
  State<_PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<_PhoneField> {
  String _code = '+381';
  late TextEditingController _numberCtrl;
  bool _internalUpdate = false;

  void _parseController() {
    final full = widget.controller.text;
    String number = full;
    for (final cc in _kCountryCodes) {
      if (full.startsWith(cc.code)) {
        _code = cc.code;
        number = full.substring(cc.code.length);
        break;
      }
    }
    _numberCtrl.text = number;
  }

  void _onParentChanged() {
    if (_internalUpdate) return;
    setState(() => _parseController());
  }

  void _onNumberChanged() {
    _internalUpdate = true;
    widget.controller.text = _code + _numberCtrl.text;
    _internalUpdate = false;
  }

  @override
  void initState() {
    super.initState();
    _numberCtrl = TextEditingController();
    _parseController();
    widget.controller.addListener(_onParentChanged);
    _numberCtrl.addListener(_onNumberChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onParentChanged);
    _numberCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(color: AppColors.mutedForeground, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              DropdownButton<String>(
                value: _code,
                underline: const SizedBox(),
                dropdownColor: AppColors.card,
                style: const TextStyle(color: AppColors.foreground, fontSize: 13),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _code = v;
                      _onNumberChanged();
                    });
                  }
                },
                items: _kCountryCodes
                    .map((cc) => DropdownMenuItem(
                          value: cc.code,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text('${cc.flag} ${cc.code}'),
                          ),
                        ))
                    .toList(),
              ),
              Container(width: 1, height: 28, color: AppColors.border),
              Expanded(
                child: TextField(
                  controller: _numberCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppColors.foreground, fontSize: 13),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    hintText: '60 123 4567',
                    hintStyle: TextStyle(color: AppColors.mutedForeground),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.foreground,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final int maxLines;

  const _Field({
    required this.controller,
    required this.label,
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
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;

  const _SwitchRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppColors.foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.mutedForeground, fontSize: 12)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _NumberPicker extends StatelessWidget {
  final String label;
  final String subtitle;
  final int value;
  final int min;
  final int max;
  final void Function(int) onChanged;

  const _NumberPicker({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppColors.foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.mutedForeground, fontSize: 12)),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed:
                    value > min ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove,
                    color: AppColors.foreground, size: 18),
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '$value',
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                onPressed:
                    value < max ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add,
                    color: AppColors.foreground, size: 18),
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropdownSetting<T> extends StatelessWidget {
  final String label;
  final String subtitle;
  final T value;
  final List<(T, String)> items;
  final void Function(T) onChanged;

  const _DropdownSetting({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppColors.foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.mutedForeground, fontSize: 12)),
              ],
            ),
          ),
          DropdownButton<T>(
            value: value,
            dropdownColor: AppColors.card,
            style: const TextStyle(color: AppColors.foreground),
            underline: const SizedBox.shrink(),
            items: items
                .map((item) => DropdownMenuItem(
                      value: item.$1,
                      child: Text(item.$2),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

class _ColorPickerDialog extends StatefulWidget {
  final String? initialColor;
  const _ColorPickerDialog({this.initialColor});

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  static const _presets = [
    '#EF4444', '#F97316', '#F59E0B', '#EAB308', '#84CC16',
    '#22C55E', '#10B981', '#14B8A6', '#06B6D4', '#0EA5E9',
    '#3B82F6', '#6366F1', '#8B5CF6', '#A855F7', '#EC4899',
    '#F43F5E', '#64748B', '#374151', '#DC2626', '#7C3AED',
  ];

  late String _selected;
  late TextEditingController _hexCtrl;
  bool _hexValid = true;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialColor ?? '#3B82F6';
    _hexCtrl = TextEditingController(text: _selected);
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  Color _parse(String hex) {
    try {
      return Color(int.parse(hex.replaceAll('#', '0xFF')));
    } catch (_) {
      return AppColors.sidebarPrimary;
    }
  }

  bool _isValidHex(String hex) {
    final clean = hex.startsWith('#') ? hex.substring(1) : hex;
    return clean.length == 6 &&
        RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(clean);
  }

  void _onHexChanged(String value) {
    final normalized =
        value.startsWith('#') ? value : '#$value';
    final valid = _isValidHex(normalized);
    setState(() {
      _hexValid = valid;
      if (valid) _selected = normalized.toUpperCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('Calendar Color',
          style: TextStyle(color: AppColors.foreground)),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: _presets.map((hex) {
                final isSelected =
                    _selected.toUpperCase() == hex.toUpperCase();
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selected = hex;
                      _hexCtrl.text = hex;
                      _hexValid = true;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    decoration: BoxDecoration(
                      color: _parse(hex),
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 3)
                          : Border.all(
                              color: Colors.white.withOpacity(0.1),
                              width: 1),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: _parse(hex).withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              )
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check,
                            color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _hexValid
                        ? _parse(_selected)
                        : AppColors.secondary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _hexCtrl,
                    style: TextStyle(
                      color: _hexValid
                          ? AppColors.foreground
                          : AppColors.destructive,
                      fontFamily: 'monospace',
                    ),
                    decoration: InputDecoration(
                      labelText: 'Hex Code',
                      hintText: '#3B82F6',
                      errorText: _hexValid
                          ? null
                          : 'Invalid hex (e.g. #3B82F6)',
                      prefixText: _hexCtrl.text.startsWith('#')
                          ? null
                          : '#',
                    ),
                    onChanged: _onHexChanged,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _hexValid
              ? () => Navigator.pop(context, _selected)
              : null,
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
