import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

String get _baseUrl {
  if (!kIsWeb && Platform.isAndroid) {
    return 'http://10.0.2.2:3001/api';
  }
  return 'http://localhost:3001/api';
}

String fixMediaUrl(String url) {
  if (!kIsWeb && Platform.isAndroid) {
    return url.replaceFirst('localhost:3001', '10.0.2.2:3001');
  }
  return url;
}

const String _tokenKey = 'auth_token';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  late final Dio _dio;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString(_tokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        handler.next(error);
      },
    ));
  }

  Dio get dio {
    if (!_initialized) {
      throw StateError('ApiClient not initialized. Call init() first.');
    }
    return _dio;
  }

  Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getMe() async {
    final res = await dio.get('/me');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> uploadMyAvatar(
      String filePath, String fileName) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final res = await dio.post('/me/avatar', data: formData);
    return res.data as Map<String, dynamic>;
  }

  Future<void> requestPasswordReset(String email) async {
    await dio.post('/auth/password-reset/request', data: {'email': email});
  }

  Future<void> confirmPasswordReset(String token, String newPassword) async {
    await dio.post('/auth/password-reset/confirm',
        data: {'token': token, 'newPassword': newPassword});
  }

  Future<Map<String, dynamic>> getDashboardSummary() async {
    final res = await dio.get('/dashboard/summary');
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getAppointments({
    String? from,
    String? to,
    String? staffId,
  }) async {
    final query = <String, dynamic>{};
    if (from != null) query['from'] = from;
    if (to != null) query['to'] = to;
    if (staffId != null) query['staffId'] = staffId;
    final res = await dio.get('/appointments', queryParameters: query);
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createAppointment(
      Map<String, dynamic> data) async {
    final res = await dio.post('/appointments', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateAppointment(
      String id, Map<String, dynamic> data) async {
    final res = await dio.patch('/appointments/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getServices() async {
    final res = await dio.get('/services');
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createService(
      Map<String, dynamic> data) async {
    final res = await dio.post('/services', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateService(
      String id, Map<String, dynamic> data) async {
    final res = await dio.patch('/services/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteService(String id) async {
    await dio.delete('/services/$id');
  }

  Future<List<dynamic>> getServiceCategories() async {
    final res = await dio.get('/service-categories');
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createServiceCategory(
      Map<String, dynamic> data) async {
    final res = await dio.post('/service-categories', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateServiceCategory(
      String id, Map<String, dynamic> data) async {
    final res = await dio.put('/service-categories/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteServiceCategory(String id) async {
    await dio.delete('/service-categories/$id');
  }

  Future<List<dynamic>> getClients({String? search}) async {
    final query = <String, dynamic>{};
    if (search != null && search.isNotEmpty) query['search'] = search;
    final res = await dio.get('/clients', queryParameters: query);
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getClient(String id) async {
    final res = await dio.get('/clients/$id');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createClient(
      Map<String, dynamic> data) async {
    final res = await dio.post('/clients', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateClient(
      String id, Map<String, dynamic> data) async {
    final res = await dio.patch('/clients/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAnalyticsOverview() async {
    final res = await dio.get('/analytics/overview');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAnalyticsRevenue() async {
    final res = await dio.get('/analytics/revenue');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAnalyticsServices() async {
    final res = await dio.get('/analytics/services');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAnalyticsStaffPerformance() async {
    final res = await dio.get('/analytics/staff-performance');
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getStaff() async {
    final res = await dio.get('/staff');
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createStaff(
      Map<String, dynamic> data) async {
    final res = await dio.post('/staff', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateStaff(
      String id, Map<String, dynamic> data) async {
    final res = await dio.patch('/staff/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteStaff(String id) async {
    await dio.delete('/staff/$id');
  }

  Future<Map<String, dynamic>> uploadLogo(
      String filePath, String fileName) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final res = await dio.post('/branding/logo', data: formData);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateAppointmentStatus(
      String id, String status) async {
    final res = await dio.patch('/appointments/$id/status',
        data: {'status': status});
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getLocations() async {
    final res = await dio.get('/locations');
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getBranding() async {
    final res = await dio.get('/branding');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateBranding(
      Map<String, dynamic> data) async {
    final res = await dio.put('/branding', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getBookingSettings() async {
    final res = await dio.get('/settings/booking');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateBookingSettings(
      Map<String, dynamic> data) async {
    final res = await dio.patch('/settings/booking', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getWorkingHours(String staffId) async {
    final res = await dio.get('/working-hours/staff/$staffId');
    return res.data as List<dynamic>;
  }

  Future<void> updateWorkingHours(
      String staffId, List<Map<String, dynamic>> days) async {
    await dio.put('/working-hours/staff/$staffId', data: {'days': days});
  }

  Future<Map<String, dynamic>> updateStaffServicePrices(
      String staffId, List<Map<String, dynamic>> prices) async {
    final res =
        await dio.patch('/staff/$staffId/service-prices', data: prices);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getAdminTenants() async {
    final res = await dio.get('/admin/tenants');
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createTenant(
      Map<String, dynamic> data) async {
    final res = await dio.post('/admin/tenants', data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getAdminTenantStaff(String tenantId) async {
    final res = await dio.get('/admin/tenants/$tenantId/staff');
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> updateAdminTenantStaff(
      String tenantId, String staffId, Map<String, dynamic> data) async {
    final res = await dio.patch(
        '/admin/tenants/$tenantId/staff/$staffId',
        data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createAdminTenantStaff(
      String tenantId, Map<String, dynamic> data) async {
    final res = await dio.post('/admin/tenants/$tenantId/staff', data: data);
    return res.data as Map<String, dynamic>;
  }
}

final apiClient = ApiClient();
