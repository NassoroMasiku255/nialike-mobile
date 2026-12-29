import 'api_client.dart';

class EventSummary {
  EventSummary.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        name = json['name'] as String? ?? '',
        eventDate = DateTime.tryParse(json['event_date'] as String? ?? ''),
        eventTime = json['event_time'] as String?,
        location = json['location'] as String?,
        coverImageUrl = json['cover_image_url'] as String?,
        totalCount = (json['total_count'] as num?)?.toInt() ?? 0,
        checkedInCount = (json['checked_in_count'] as num?)?.toInt() ?? 0;

  final int id;
  final String name;
  final DateTime? eventDate;
  final String? eventTime;
  final String? location;
  final String? coverImageUrl;
  final int totalCount;
  final int checkedInCount;
}

class CheckIn {
  CheckIn.fromJson(Map<String, dynamic> json)
      : name = json['name'] as String? ?? '',
        uniqueId = json['unique_id'] as String? ?? '',
        cardType = json['card_type'] as String? ?? 'single',
        checkedInAt = DateTime.tryParse(json['checked_in_at'] as String? ?? '')
            ?.toLocal();

  final String name;
  final String uniqueId;
  final String cardType;
  final DateTime? checkedInAt;
}

class GuestInfo {
  GuestInfo.fromJson(Map<String, dynamic> json)
      : invitationId = json['invitation_id'] as int,
        name = json['name'] as String? ?? '',
        uniqueId = json['unique_id'] as String? ?? '',
        phone = json['phone'] as String?,
        cardType = json['card_type'] as String? ?? 'single',
        people = (json['people'] as num?)?.toInt() ?? 1,
        tableNumber = json['table_number']?.toString(),
        category = json['category'] as String?,
        paidAmount = (json['paid_amount'] as num?)?.toDouble() ?? 0,
        pledgedAmount = (json['pledged_amount'] as num?)?.toDouble() ?? 0,
        balance = (json['balance'] as num?)?.toDouble() ?? 0,
        qualifies = json['qualifies'] as bool? ?? true,
        attended = json['attendance_status'] == 'attended',
        checkedInAt = DateTime.tryParse(json['checked_in_at'] as String? ?? '')
            ?.toLocal();

  final int invitationId;
  final String name;
  final String uniqueId;
  final String? phone;
  final String cardType;
  final int people;
  final String? tableNumber;
  final String? category;
  final double paidAmount;
  final double pledgedAmount;
  final double balance;
  final bool qualifies;
  final bool attended;
  final DateTime? checkedInAt;
}

/// Result of a verify or check-in call: `status` is one of
/// valid, already_checked_in, checked_in, not_found.
class ScanResult {
  ScanResult(this.status, this.message, this.guest,
      {this.checkedIn, this.total});

  final String status;
  final String message;
  final GuestInfo? guest;
  final int? checkedIn;
  final int? total;
}

/// Check-in endpoints shared with the standalone NiaLike scanner app.
class ScannerApi {
  ScannerApi._();

  static final ScannerApi instance = ScannerApi._();

  Future<List<EventSummary>> events() async {
    final data = await ApiClient.instance.get('/api/v1/events');
    return (data['events'] as List)
        .map((e) => EventSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<(EventSummary, List<CheckIn>)> event(int id) async {
    final data = await ApiClient.instance.get('/api/v1/events/$id');
    return (
      EventSummary.fromJson(data['event'] as Map<String, dynamic>),
      (data['recent_check_ins'] as List)
          .map((e) => CheckIn.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ScanResult> verify(int eventId, String code) =>
      _scan('/api/v1/events/$eventId/verify', {'code': code});

  Future<ScanResult> checkIn(int eventId, int invitationId) => _scan(
      '/api/v1/events/$eventId/check-in', {'invitation_id': invitationId});

  Future<ScanResult> _scan(String path, Map<String, dynamic> body) async {
    Map<String, dynamic> data;
    try {
      data = await ApiClient.instance.post(path, body: body);
    } on ApiException catch (e) {
      // not_found (404) and already_checked_in (409) are results, not failures.
      if (e.data == null || e.data!['status'] == null) rethrow;
      data = e.data!;
    }
    final stats = data['stats'] as Map<String, dynamic>?;
    return ScanResult(
      data['status'] as String,
      data['message'] as String? ?? '',
      data['guest'] == null
          ? null
          : GuestInfo.fromJson(data['guest'] as Map<String, dynamic>),
      checkedIn: (stats?['checked_in'] as num?)?.toInt(),
      total: (stats?['total'] as num?)?.toInt(),
    );
  }
}
