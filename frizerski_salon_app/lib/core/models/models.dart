enum UserRole { ADMIN, RECEPTION, STAFF, SUPERADMIN }

UserRole userRoleFromString(String s) {
  switch (s.toUpperCase()) {
    case 'ADMIN':
      return UserRole.ADMIN;
    case 'RECEPTION':
      return UserRole.RECEPTION;
    case 'STAFF':
      return UserRole.STAFF;
    case 'SUPERADMIN':
      return UserRole.SUPERADMIN;
    default:
      return UserRole.STAFF;
  }
}

class User {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? avatar;
  final String? salonId;
  final String? salonName;
  final String? salonSlug;
  final String? defaultCurrency;

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.avatar,
    this.salonId,
    this.salonName,
    this.salonSlug,
    this.defaultCurrency,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: userRoleFromString(json['role']?.toString() ?? 'STAFF'),
      avatar: json['avatar']?.toString(),
      salonId: json['salonId']?.toString(),
      salonName: json['salonName']?.toString(),
      salonSlug: json['salonSlug']?.toString(),
      defaultCurrency: json['defaultCurrency']?.toString(),
    );
  }
}

class Staff {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? displayName;
  final String? avatar;
  final String? color;
  final String role;
  final List<String> services;
  final Map<String, double> servicePrices;
  final bool active;

  Staff({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.displayName,
    this.avatar,
    this.color,
    required this.role,
    required this.services,
    this.servicePrices = const {},
    this.active = true,
  });

  String get name => displayName ?? '$firstName $lastName'.trim();

  factory Staff.fromJson(Map<String, dynamic> json) {
    String firstName = json['firstName']?.toString() ?? '';
    String lastName = json['lastName']?.toString() ?? '';
    if (firstName.isEmpty && lastName.isEmpty) {
      final fullName = json['name']?.toString() ?? '';
      final parts = fullName.split(' ');
      firstName = parts.isNotEmpty ? parts.first : '';
      lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    }
    return Staff(
      id: json['id']?.toString() ?? '',
      firstName: firstName,
      lastName: lastName,
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      displayName: json['displayName']?.toString(),
      avatar: json['avatar']?.toString(),
      color: json['color']?.toString(),
      role: json['role']?.toString() ?? 'stylist',
      services: (json['services'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      servicePrices: (json['servicePrices'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0.0)),
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'displayName': displayName,
        'avatar': avatar,
        'color': color,
        'role': role,
        'services': services,
      };
}

class Service {
  final String id;
  final String name;
  final String? description;
  final String? categoryId;
  final String? categoryName;
  final int duration;
  final double price;
  final bool active;
  final List<String> eligibleStaff;

  Service({
    required this.id,
    required this.name,
    this.description,
    this.categoryId,
    this.categoryName,
    required this.duration,
    required this.price,
    required this.active,
    required this.eligibleStaff,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      categoryId: json['categoryId']?.toString(),
      categoryName: json['categoryName']?.toString(),
      duration: (json['duration'] as num?)?.toInt() ?? 30,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      active: json['active'] as bool? ?? true,
      eligibleStaff: (json['eligibleStaff'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'categoryId': categoryId,
        'duration': duration,
        'price': price,
        'active': active,
        'eligibleStaff': eligibleStaff,
      };
}

class ServiceCategory {
  final String id;
  final String name;
  final String? description;
  final String? icon;
  final int? displayOrder;
  final bool? active;
  final int? serviceCount;

  ServiceCategory({
    required this.id,
    required this.name,
    this.description,
    this.icon,
    this.displayOrder,
    this.active,
    this.serviceCount,
  });

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    return ServiceCategory(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      icon: json['icon']?.toString(),
      displayOrder: (json['displayOrder'] as num?)?.toInt(),
      active: json['active'] as bool?,
      serviceCount: (json['serviceCount'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'icon': icon,
        'displayOrder': displayOrder,
        'active': active,
      };
}

class Client {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? avatar;
  final String? notes;
  final String? lastVisit;
  final int totalVisits;
  final int noShowCount;
  final List<String> tags;
  final String createdAt;

  Client({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.avatar,
    this.notes,
    this.lastVisit,
    required this.totalVisits,
    required this.noShowCount,
    required this.tags,
    required this.createdAt,
  });

  String get fullName => '$firstName $lastName';

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      avatar: json['avatar']?.toString(),
      notes: json['notes']?.toString(),
      lastVisit: json['lastVisit']?.toString(),
      totalVisits: (json['totalVisits'] as num?)?.toInt() ?? 0,
      noShowCount: (json['noShowCount'] as num?)?.toInt() ?? 0,
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'notes': notes,
        'tags': tags,
      };
}

class AppointmentServiceItem {
  final String id;
  final String serviceId;
  final String serviceName;
  final String currency;
  final double price;
  final int duration;

  AppointmentServiceItem({
    required this.id,
    required this.serviceId,
    required this.serviceName,
    required this.currency,
    required this.price,
    required this.duration,
  });

  factory AppointmentServiceItem.fromJson(Map<String, dynamic> json) {
    return AppointmentServiceItem(
      id: json['id']?.toString() ?? '',
      serviceId: json['serviceId']?.toString() ?? '',
      serviceName: json['serviceName']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'USD',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      duration: (json['duration'] as num?)?.toInt() ?? 30,
    );
  }
}

class Appointment {
  final String id;
  final String clientId;
  final String staffId;
  final String startTime;
  final String endTime;
  final String status;
  final Client? client;
  final Staff? staff;
  final double? totalPrice;
  final String? notes;
  final String? source;
  final String? locationName;
  final List<AppointmentServiceItem>? services;

  Appointment({
    required this.id,
    required this.clientId,
    required this.staffId,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.client,
    this.staff,
    this.totalPrice,
    this.notes,
    this.source,
    this.locationName,
    this.services,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id']?.toString() ?? '',
      clientId: json['clientId']?.toString() ?? '',
      staffId: json['staffId']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      client: json['client'] != null
          ? Client.fromJson(json['client'] as Map<String, dynamic>)
          : null,
      staff: json['staff'] != null
          ? Staff.fromJson(json['staff'] as Map<String, dynamic>)
          : null,
      totalPrice: (json['totalPrice'] as num?)?.toDouble(),
      notes: json['notes']?.toString(),
      source: json['source']?.toString(),
      locationName: json['locationName']?.toString(),
      services: (json['services'] as List<dynamic>?)
          ?.map((e) =>
              AppointmentServiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'clientId': clientId,
        'staffId': staffId,
        'startTime': startTime,
        'endTime': endTime,
        'status': status,
        'notes': notes,
      };
}

class DashboardSummary {
  final int todayAppointments;
  final int weekAppointments;
  final int noShows;
  final int newClients;
  final Map<String, double> revenue;
  final List<Appointment> upcomingAppointments;

  DashboardSummary({
    required this.todayAppointments,
    required this.weekAppointments,
    required this.noShows,
    required this.newClients,
    required this.revenue,
    required this.upcomingAppointments,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final revenueRaw = json['revenue'] as Map<String, dynamic>? ?? {};
    final revenue = revenueRaw.map(
      (k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0.0),
    );
    return DashboardSummary(
      todayAppointments: (json['todayAppointments'] as num?)?.toInt() ?? 0,
      weekAppointments: (json['weekAppointments'] as num?)?.toInt() ?? 0,
      noShows: (json['noShows'] as num?)?.toInt() ?? 0,
      newClients: (json['newClients'] as num?)?.toInt() ?? 0,
      revenue: revenue,
      upcomingAppointments:
          (json['upcomingAppointments'] as List<dynamic>? ?? [])
              .map((e) => Appointment.fromJson(e as Map<String, dynamic>))
              .toList(),
    );
  }
}

class AnalyticsOverview {
  final List<Map<String, dynamic>> occupancyByDay;
  final List<Map<String, dynamic>> topServices;
  final List<Map<String, dynamic>> revenueByMonth;
  final double noShowRate;
  final double clientRetention;

  AnalyticsOverview({
    required this.occupancyByDay,
    required this.topServices,
    required this.revenueByMonth,
    required this.noShowRate,
    required this.clientRetention,
  });

  factory AnalyticsOverview.fromJson(Map<String, dynamic> json) {
    return AnalyticsOverview(
      occupancyByDay: (json['occupancyByDay'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      topServices: (json['topServices'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      revenueByMonth: (json['revenueByMonth'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      noShowRate: (json['noShowRate'] as num?)?.toDouble() ?? 0.0,
      clientRetention: (json['clientRetention'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class TenantBranding {
  final String id;
  final String? primaryColor;
  final String? logoUrl;
  final String? bookingPageTitle;
  final String? bookingPageDescription;
  final String? tenantName;
  final String? tenantPhone;
  final String? tenantEmail;
  final bool showStaffPhotos;
  final bool showPrices;
  final bool allowNotes;
  final String? slug;
  final String? bookingUrl;

  TenantBranding({
    required this.id,
    this.primaryColor,
    this.logoUrl,
    this.bookingPageTitle,
    this.bookingPageDescription,
    this.tenantName,
    this.tenantPhone,
    this.tenantEmail,
    required this.showStaffPhotos,
    required this.showPrices,
    required this.allowNotes,
    this.slug,
    this.bookingUrl,
  });

  factory TenantBranding.fromJson(Map<String, dynamic> json) {
    return TenantBranding(
      id: json['id']?.toString() ?? '',
      primaryColor: json['primaryColor']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      bookingPageTitle: json['bookingPageTitle']?.toString(),
      bookingPageDescription: json['bookingPageDescription']?.toString(),
      tenantName: json['tenantName']?.toString(),
      tenantPhone: json['tenantPhone']?.toString(),
      tenantEmail: json['tenantEmail']?.toString(),
      showStaffPhotos: json['showStaffPhotos'] as bool? ?? true,
      showPrices: json['showPrices'] as bool? ?? true,
      allowNotes: json['allowNotes'] as bool? ?? true,
      slug: json['slug']?.toString(),
      bookingUrl: json['bookingUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'primaryColor': primaryColor,
        'logoUrl': logoUrl,
        'bookingPageTitle': bookingPageTitle,
        'bookingPageDescription': bookingPageDescription,
        'tenantName': tenantName,
        'tenantPhone': tenantPhone,
        'tenantEmail': tenantEmail,
        'showStaffPhotos': showStaffPhotos,
        'showPrices': showPrices,
        'allowNotes': allowNotes,
      };
}

class BookingSettings {
  final bool autoConfirmBookings;
  final int maxBookingDaysAhead;
  final int bookingSlotIntervalMinutes;
  final String? defaultCurrency;

  BookingSettings({
    required this.autoConfirmBookings,
    required this.maxBookingDaysAhead,
    required this.bookingSlotIntervalMinutes,
    this.defaultCurrency,
  });

  factory BookingSettings.fromJson(Map<String, dynamic> json) {
    return BookingSettings(
      autoConfirmBookings: json['autoConfirmBookings'] as bool? ?? false,
      maxBookingDaysAhead:
          (json['maxBookingDaysAhead'] as num?)?.toInt() ?? 30,
      bookingSlotIntervalMinutes:
          (json['bookingSlotIntervalMinutes'] as num?)?.toInt() ?? 30,
      defaultCurrency: json['defaultCurrency']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'autoConfirmBookings': autoConfirmBookings,
        'maxBookingDaysAhead': maxBookingDaysAhead,
        'bookingSlotIntervalMinutes': bookingSlotIntervalMinutes,
        'defaultCurrency': defaultCurrency,
      };
}

class WorkingHoursDto {
  final String id;
  final String locationId;
  final String? staffId;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final bool active;

  WorkingHoursDto({
    required this.id,
    required this.locationId,
    this.staffId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.active,
  });

  factory WorkingHoursDto.fromJson(Map<String, dynamic> json) {
    return WorkingHoursDto(
      id: json['id']?.toString() ?? '',
      locationId: json['locationId']?.toString() ?? '',
      staffId: json['staffId']?.toString(),
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 0,
      startTime: json['startTime']?.toString() ?? '09:00',
      endTime: json['endTime']?.toString() ?? '18:00',
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'locationId': locationId,
        'staffId': staffId,
        'dayOfWeek': dayOfWeek,
        'startTime': startTime,
        'endTime': endTime,
        'active': active,
      };
}

class TenantListItem {
  final String id;
  final String name;
  final String slug;
  final String email;
  final String createdAt;
  final String? planName;
  final int locationCount;
  final int staffCount;

  TenantListItem({
    required this.id,
    required this.name,
    required this.slug,
    required this.email,
    required this.createdAt,
    this.planName,
    required this.locationCount,
    required this.staffCount,
  });

  factory TenantListItem.fromJson(Map<String, dynamic> json) {
    return TenantListItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
      planName: json['planName']?.toString(),
      locationCount: (json['locationCount'] as num?)?.toInt() ?? 0,
      staffCount: (json['staffCount'] as num?)?.toInt() ?? 0,
    );
  }
}
