import 'package:flutter_test/flutter_test.dart';
import 'package:nialike/services/scanner_api.dart';

void main() {
  test('guest info parses the verify response', () {
    final guest = GuestInfo.fromJson({
      'invitation_id': 7,
      'name': 'Jane Doe',
      'unique_id': 'G2-ABCD1234',
      'card_type': 'double',
      'people': 2,
      'table_number': 4,
      'paid_amount': 150000,
      'pledged_amount': 200000,
      'balance': 50000,
      'qualifies': true,
      'attendance_status': 'attended',
      'checked_in_at': '2026-12-14T10:00:00+03:00',
    });

    expect(guest.invitationId, 7);
    expect(guest.people, 2);
    expect(guest.tableNumber, '4');
    expect(guest.balance, 50000);
    expect(guest.attended, isTrue);
    expect(guest.checkedInAt, isNotNull);
  });

  test('event summary tolerates missing counts', () {
    final event = EventSummary.fromJson(
        {'id': 1, 'name': 'Wedding', 'event_date': '2026-12-20'});
    expect(event.totalCount, 0);
    expect(event.eventDate, DateTime(2026, 12, 20));
  });
}
