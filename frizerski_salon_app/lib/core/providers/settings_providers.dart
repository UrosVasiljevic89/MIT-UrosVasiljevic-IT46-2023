import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../models/models.dart';

final brandingProvider = FutureProvider<TenantBranding>((ref) async {
  try {
    final data = await apiClient.getBranding();
    return TenantBranding.fromJson(data);
  } catch (_) {
    return TenantBranding(
      id: '',
      showStaffPhotos: true,
      showPrices: true,
      allowNotes: true,
    );
  }
});

final bookingSettingsProvider = FutureProvider<BookingSettings>((ref) async {
  try {
    final data = await apiClient.getBookingSettings();
    return BookingSettings.fromJson(data);
  } catch (_) {
    return BookingSettings(
      autoConfirmBookings: false,
      maxBookingDaysAhead: 30,
      bookingSlotIntervalMinutes: 15,
    );
  }
});

String currencySymbol(String? code) {
  switch (code) {
    case 'EUR':
      return '€';
    case 'GBP':
      return '£';
    case 'RSD':
      return 'RSD';
    case 'USD':
    default:
      return '\$';
  }
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    if (i != 0 && fromEnd % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatNumber(num amount, {int decimals = 2}) {
  final isNegative = amount < 0;
  final fixed = amount.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final grouped = _groupThousands(parts[0]);
  final formatted = parts.length > 1 && decimals > 0
      ? '$grouped,${parts[1]}'
      : grouped;
  return isNegative ? '-$formatted' : formatted;
}

String formatPrice(String? currencyCode, num amount, {int decimals = 2}) {
  final symbol = currencySymbol(currencyCode);
  final formatted = formatNumber(amount, decimals: decimals);
  if (currencyCode == 'RSD') {
    return '$formatted $symbol';
  }
  return '$symbol$formatted';
}

String formatPriceCompact(String? currencyCode, num amount) {
  final abs = amount.abs();
  String number;
  if (abs >= 1000000) {
    number = '${formatNumber(amount / 1000000, decimals: 1)}M';
  } else if (abs >= 1000) {
    number = '${formatNumber(amount / 1000, decimals: 1)}K';
  } else {
    return formatPrice(currencyCode, amount, decimals: 0);
  }
  final symbol = currencySymbol(currencyCode);
  if (currencyCode == 'RSD') {
    return '$number $symbol';
  }
  return '$symbol$number';
}
