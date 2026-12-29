import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const String apiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://nialike.co.tz',
);

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.data});

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? data;

  bool get unauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'nialike_mobile_token';

  String? _token;
  Map<String, dynamic>? currentUser;

  bool get isLoggedIn => _token != null;

  Future<bool> restoreSession() async {
    _token = kIsWeb ? null : await _storage.read(key: _tokenKey);
    if (_token == null) return false;
    try {
      final res = await get('/api/v1/me');
      currentUser = res['user'] as Map<String, dynamic>?;
      return currentUser != null;
    } on ApiException catch (e) {
      if (e.unauthorized) await clearSession();
      return !e.unauthorized && _token != null;
    }
  }

  Future<void> login(String identifier, String password) async {
    final res = await post('/api/v1/login', body: {
      'login': identifier.trim(),
      'password': password,
      'device_name': kIsWeb
          ? 'NiaLike Web (Chrome)'
          : 'NiaLike Mobile (${Platform.operatingSystem})',
    });
    _token = res['token'] as String;
    currentUser = res['user'] as Map<String, dynamic>?;
    if (!kIsWeb) await _storage.write(key: _tokenKey, value: _token);
  }

  Future<void> register({
    required String name,
    required String phoneNumber,
    String? email,
    required String password,
    required String passwordConfirmation,
    required bool acceptedTerms,
  }) async {
    final res = await post('/api/v1/register', body: {
      'name': name.trim(),
      'phone_number': phoneNumber.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
      'accepted_terms': acceptedTerms,
      'device_name': kIsWeb
          ? 'NiaLike Web (Chrome)'
          : 'NiaLike Mobile (${Platform.operatingSystem})',
    });
    _token = res['token'] as String;
    currentUser = res['user'] as Map<String, dynamic>?;
    if (!kIsWeb) await _storage.write(key: _tokenKey, value: _token);
  }

  Future<void> logout() async {
    try {
      await post('/api/v1/logout');
    } catch (_) {}
    await clearSession();
  }

  Future<Map<String, dynamic>> deleteAccount(String currentPassword) =>
      post('/api/v1/account/delete',
          body: {'current_password': currentPassword});

  Future<void> clearSession() async {
    _token = null;
    currentUser = null;
    if (!kIsWeb) await _storage.delete(key: _tokenKey);
  }

  // Profile & Dashboard
  Future<Map<String, dynamic>> dashboard() => get('/api/v1/dashboard');

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phoneNumber,
    String? email,
  }) async {
    final res = await put('/api/v1/profile', body: {
      'name': name.trim(),
      'phone_number': phoneNumber?.trim(),
      'email': email?.trim(),
    });
    if (res['user'] is Map<String, dynamic>) {
      currentUser = res['user'] as Map<String, dynamic>;
    }
    return res;
  }

  Future<Map<String, dynamic>> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) =>
      put('/api/v1/profile/password', body: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      });

  Future<Map<String, dynamic>> logoutOtherDevices(String currentPassword) =>
      post('/api/v1/profile/logout-devices',
          body: {'current_password': currentPassword});

  // Events
  Future<List<Map<String, dynamic>>> events({
    String status = 'active',
    String search = '',
    String sort = 'date_asc',
  }) async {
    final qp = {
      'status': status,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      'sort': sort,
    };
    final res = await get('/api/v1/app/events', query: qp);
    return List<Map<String, dynamic>>.from(res['events'] as List? ?? []);
  }

  Future<Map<String, dynamic>> eventDetail(int eventId) async {
    final res = await get('/api/v1/app/events/$eventId');
    return Map<String, dynamic>.from(res['event'] as Map);
  }

  Future<Map<String, dynamic>> createEvent(Map<String, String> fields,
          {File? coverImage}) =>
      multipart('/api/v1/app/events',
          fields: fields, file: coverImage, fileField: 'cover_image');

  Future<Map<String, dynamic>> updateEvent(
          int eventId, Map<String, String> fields, {File? coverImage}) =>
      multipart('/api/v1/app/events/$eventId',
          fields: fields, file: coverImage, fileField: 'cover_image');

  Future<void> deleteEvent(int eventId) =>
      delete('/api/v1/app/events/$eventId');

  // Payment methods (max 5 per event)
  Future<Map<String, dynamic>> addPaymentMethod(
          int eventId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/payment-methods', body: body);

  Future<void> deletePaymentMethod(int eventId, int methodId) =>
      delete('/api/v1/app/events/$eventId/payment-methods/$methodId');

  // Guests & payments
  Future<Map<String, dynamic>> guests(int eventId,
          {String search = '', String paymentStatus = 'all'}) =>
      get('/api/v1/app/events/$eventId/guests', query: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'payment_status': paymentStatus,
      });

  Future<Map<String, dynamic>> createGuest(
          int eventId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/guests', body: body);

  Future<Map<String, dynamic>> updateGuest(
          int eventId, int guestId, Map<String, dynamic> body) =>
      put('/api/v1/app/events/$eventId/guests/$guestId', body: body);

  Future<void> deleteGuest(int eventId, int guestId) =>
      delete('/api/v1/app/events/$eventId/guests/$guestId');

  Future<Map<String, dynamic>> toggleGuestEligibility(
          int eventId, int guestId) =>
      patch(
          '/api/v1/app/events/$eventId/guests/$guestId/invitation-eligibility');

  Future<Map<String, dynamic>> recordPayment(
          int eventId, int guestId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/guests/$guestId/payments', body: body);

  Future<Map<String, dynamic>> deletePayment(
          int eventId, int guestId, int paymentId) =>
      delete('/api/v1/app/events/$eventId/guests/$guestId/payments/$paymentId');

  Future<Map<String, dynamic>> sendGuestMessage(
          int eventId, int guestId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/guests/$guestId/send-message',
          body: body);

  // Invitations & card templates
  Future<Map<String, dynamic>> invitations(int eventId,
          {String search = '', String sendStatus = 'all'}) =>
      get('/api/v1/app/events/$eventId/invitations', query: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'send_status': sendStatus,
      });

  Future<Map<String, dynamic>> updateCardTemplate(int eventId,
          {File? templateFile, required bool stampGuestName}) =>
      multipart(
        '/api/v1/app/events/$eventId/invitations/card-templates',
        fields: {'stamp_guest_name': stampGuestName ? '1' : '0'},
        file: templateFile,
        fileField: 'card_template',
      );

  Future<Map<String, dynamic>> uploadGuestCard(
          int eventId, int invitationId, File cardFile,
          {bool? stampGuestName}) =>
      multipart(
        '/api/v1/app/events/$eventId/invitations/$invitationId/upload-card',
        fields: {
          if (stampGuestName != null)
            'stamp_guest_name': stampGuestName ? '1' : '0'
        },
        file: cardFile,
        fileField: 'card_image',
      );

  Future<Map<String, dynamic>> updateCardType(
          int eventId, int invitationId, String cardType) =>
      post('/api/v1/app/events/$eventId/invitations/$invitationId/card-type',
          body: {'card_type': cardType});

  Future<Map<String, dynamic>> sendWhatsAppInvitation(
          int eventId, int invitationId,
          {String? templateName, String? templateLanguage}) =>
      post('/api/v1/app/events/$eventId/invitations/$invitationId/send', body: {
        if (templateName != null) 'template_name': templateName,
        if (templateLanguage != null) 'template_language': templateLanguage,
      });

  Future<Map<String, dynamic>> sendSmsInvitation(int eventId, int invitationId,
          {int? smsTemplateId}) =>
      post('/api/v1/app/events/$eventId/invitations/$invitationId/send-sms',
          body: {
            if (smsTemplateId != null) 'sms_template_id': smsTemplateId,
          });

  // Budget
  Future<Map<String, dynamic>> budget(int eventId) =>
      get('/api/v1/app/events/$eventId/budget');

  Future<Map<String, dynamic>> addBudgetItem(
          int eventId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/budget', body: body);

  Future<Map<String, dynamic>> updateBudgetItem(
          int eventId, int itemId, Map<String, dynamic> body) =>
      put('/api/v1/app/events/$eventId/budget/$itemId', body: body);

  Future<void> deleteBudgetItem(int eventId, int itemId) =>
      delete('/api/v1/app/events/$eventId/budget/$itemId');

  Future<Map<String, dynamic>> updateEstimatedGuests(
          int eventId, int? estimatedGuests) =>
      put('/api/v1/app/events/$eventId/budget/estimated-guests',
          body: {'estimated_guests': estimatedGuests});

  // Reports & Buy Messages
  Future<Map<String, dynamic>> paymentReport(int eventId) =>
      get('/api/v1/app/events/$eventId/report');

  Future<Map<String, dynamic>> messageReport(int eventId,
          {String channel = 'all'}) =>
      get('/api/v1/app/events/$eventId/messages-report',
          query: {'channel': channel});

  Future<Map<String, dynamic>> buyMessagesInfo(int eventId) =>
      get('/api/v1/app/events/$eventId/messages/buy');

  Future<Map<String, dynamic>> buyMessagesSubmit(
          int eventId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/messages/buy', body: body);

  // Event Closing & Thank-You
  Future<Map<String, dynamic>> closingSummary(int eventId,
          {String scope = 'invited'}) =>
      get('/api/v1/app/events/$eventId/closing', query: {'scope': scope});

  Future<Map<String, dynamic>> sendThankYou(
          int eventId, int guestId, Map<String, dynamic> body) =>
      post('/api/v1/app/events/$eventId/closing/thank-you/$guestId',
          body: body);

  Future<Map<String, dynamic>> closeEvent(int eventId) =>
      post('/api/v1/app/events/$eventId/close');
  Future<Map<String, dynamic>> reopenEvent(int eventId) =>
      post('/api/v1/app/events/$eventId/reopen');

  // Core HTTP helpers
  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path,
          {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) =>
      _send('PUT', path, body: body);

  Future<Map<String, dynamic>> patch(String path,
          {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> multipart(
    String path, {
    Map<String, String> fields = const {},
    File? file,
    String fileField = 'file',
  }) async {
    final uri = Uri.parse('$apiBaseUrl$path');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Accept'] = 'application/json';
    if (_token != null) request.headers['Authorization'] = 'Bearer $_token';
    request.fields.addAll(fields);
    if (file != null) {
      request.files
          .add(await http.MultipartFile.fromPath(fileField, file.path));
    }

    http.StreamedResponse streamed;
    try {
      streamed = await request.send().timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw ApiException('Upload timed out. Check your internet connection.');
    } on SocketException {
      throw ApiException('No internet connection. Check your data or Wi-Fi.');
    }

    final response = await http.Response.fromStream(streamed);
    return _handleResponse(response, path);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$apiBaseUrl$path').replace(queryParameters: query);
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };

    http.Response response;
    try {
      final future = switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' =>
          http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PUT' => http.put(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PATCH' =>
          http.patch(uri, headers: headers, body: jsonEncode(body ?? {})),
        'DELETE' => http.delete(uri, headers: headers),
        _ => throw ArgumentError('Unsupported HTTP method $method'),
      };
      response = await future.timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw ApiException('The server took too long to answer. Try again.');
    } on SocketException {
      throw ApiException('No internet connection. Check your data or Wi-Fi.');
    } on http.ClientException {
      throw ApiException('Could not reach NiaLike. Check your internet.');
    }

    return _handleResponse(response, path);
  }

  Future<Map<String, dynamic>> _handleResponse(
      http.Response response, String path) async {
    if (kDebugMode && response.statusCode >= 400) {
      debugPrint('API $path -> ${response.statusCode}: ${response.body}');
    }

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    if (response.statusCode == 401 && path != '/api/v1/login') {
      await clearSession();
      throw ApiException('Your session ended. Please log in again.',
          statusCode: 401, data: data);
    }

    String message = data['message'] as String? ??
        'Request failed (${response.statusCode}).';
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) message = first.first.toString();
    }
    if (response.statusCode == 429)
      message = 'Too many attempts. Wait a minute and try again.';
    if (response.statusCode >= 500) {
      message =
          'Server error (${response.statusCode})${message.isNotEmpty ? ': $message' : ''}';
    } else if (response.statusCode == 404) {
      message = 'Report endpoint not found (404).';
    } else if (response.statusCode == 403) {
      message = 'Permission denied (403): $message';
    }

    throw ApiException(message, statusCode: response.statusCode, data: data);
  }
}
