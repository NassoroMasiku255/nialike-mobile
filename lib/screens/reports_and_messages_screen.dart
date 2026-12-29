import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/api_client.dart';
import '../widgets/ui_kit.dart';

class _MessageFilterSection extends StatelessWidget {
  const _MessageFilterSection({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: options.map((option) {
                final isSelected = option.$1 == selected;
                return Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: Text(option.$2),
                    selected: isSelected,
                    onSelected: (_) => onSelected(option.$1),
                    selectedColor: brandColor.withValues(alpha: 0.14),
                    side: BorderSide(
                        color: isSelected
                            ? brandColor.withValues(alpha: 0.45)
                            : const Color(0xFFE4E4E7)),
                    labelStyle: TextStyle(
                      color: isSelected ? brandColor : mutedColor,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentReportScreen extends StatefulWidget {
  const PaymentReportScreen(
      {super.key, required this.eventId, required this.eventName});
  final int eventId;
  final String eventName;

  @override
  State<PaymentReportScreen> createState() => _PaymentReportScreenState();
}

class _PaymentReportScreenState extends State<PaymentReportScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.paymentReport(widget.eventId);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (_data?['summary'] as Map?) ?? {};
    final recent = List<Map<String, dynamic>>.from(
        _data?['recent_payments'] as List? ?? []);

    return Scaffold(
      appBar: AppBar(title: Text('Payment Report · ${widget.eventName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetry(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.55,
                        children: [
                          StatCard(
                              label: 'Total Pledged',
                              value: formatTzs(s['total_pledged'] as num?)),
                          StatCard(
                              label: 'Total Collected',
                              value: formatTzs(s['total_paid'] as num?),
                              subtitle: '${s['collection_rate'] ?? 0}% rate',
                              accent: Colors.green.shade700),
                          StatCard(
                              label: 'Outstanding',
                              value: formatTzs(s['outstanding'] as num?),
                              accent: Colors.orange.shade700),
                          StatCard(
                              label: 'Est. Attendance',
                              value: '${s['estimated_attendance'] ?? 0}',
                              subtitle:
                                  '${s['singles'] ?? 0} single · ${s['doubles'] ?? 0} double'),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text('Recent Payments',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Card(
                        child: recent.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No payments recorded yet.',
                                    style: TextStyle(color: mutedColor)))
                            : Column(
                                children: recent
                                    .map((p) => ListTile(
                                          dense: true,
                                          title: Text(
                                              p['guest_name']?.toString() ?? '',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600)),
                                          subtitle: Text(
                                              '${p['method']} · ${p['paid_at'] ?? ''}'),
                                          trailing: Text(
                                              formatTzs(p['amount'] as num?),
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      Colors.green.shade700)),
                                        ))
                                    .toList(),
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class MessageReportScreen extends StatefulWidget {
  const MessageReportScreen(
      {super.key, required this.eventId, required this.eventName});
  final int eventId;
  final String eventName;

  @override
  State<MessageReportScreen> createState() => _MessageReportScreenState();
}

class _MessageReportScreenState extends State<MessageReportScreen> {
  Map<String, dynamic>? _data;
  String _channel = 'all';
  String _statusFilter = 'all';
  String _typeFilter = 'all';
  bool _loading = true;
  String? _error;

  String _messageTypeLabel(String type) {
    switch (type) {
      case 'invitation':
        return 'Invitation';
      case 'reminder':
        return 'Reminder';
      case 'payment_thank_you':
        return 'Payment thank-you';
      case 'event_thank_you':
        return 'Event thank-you';
      case 'details_link':
        return 'Details link';
      default:
        return 'Custom message';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance
          .messageReport(widget.eventId, channel: _channel);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wa = (_data?['whatsapp'] as Map?) ?? {};
    final sms = (_data?['sms'] as Map?) ?? {};
    var messages =
        List<Map<String, dynamic>>.from(_data?['messages'] as List? ?? []);
    if (_channel != 'all') {
      messages =
          messages.where((message) => message['channel'] == _channel).toList();
    }
    if (_statusFilter != 'all') {
      messages = messages.where((message) {
        final status = (message['status'] ?? '').toString();
        if (_statusFilter == 'pending') {
          return status == 'pending' ||
              status == 'queued' ||
              status == 'accepted';
        }
        return status == _statusFilter;
      }).toList();
    }
    if (_typeFilter != 'all') {
      messages = messages
          .where((message) =>
              (message['message_type'] ?? 'custom').toString() == _typeFilter)
          .toList();
    }

    return Scaffold(
      appBar: AppBar(title: Text('Messages · ${widget.eventName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetry(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.5,
                        children: [
                          StatCard(
                            label: 'WhatsApp Sent',
                            value: '${wa['sent'] ?? 0}',
                            subtitle:
                                'Delivered ${wa['delivered'] ?? 0} · Bal ${wa['balance'] ?? 0}',
                            accent: Colors.green.shade700,
                          ),
                          StatCard(
                            label: 'Normal SMS Sent',
                            value: '${sms['sent'] ?? 0}',
                            subtitle:
                                'Delivered ${sms['delivered'] ?? 0} · Bal ${sms['balance'] ?? 0}',
                            accent: Colors.indigo,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8F1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF2D7B8)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.tips_and_updates_outlined,
                                size: 20, color: Color(0xFFC96A16)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Use the channel and purpose filters to reconcile invitations, reminders and thank-you messages. Failed or pending records should be reviewed before re-sending.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: mutedColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Message activity',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      _MessageFilterSection(
                        label: 'Channel',
                        options: const [
                          ('all', 'All'),
                          ('whatsapp', 'WhatsApp'),
                          ('sms', 'Normal SMS'),
                        ],
                        selected: _channel,
                        onSelected: (value) {
                          setState(() => _channel = value);
                          _load();
                        },
                      ),
                      _MessageFilterSection(
                        label: 'Delivery status',
                        options: const [
                          ('all', 'All'),
                          ('sent', 'Sent'),
                          ('delivered', 'Delivered'),
                          ('read', 'Read'),
                          ('pending', 'Pending'),
                          ('failed', 'Failed'),
                        ],
                        selected: _statusFilter,
                        onSelected: (value) =>
                            setState(() => _statusFilter = value),
                      ),
                      _MessageFilterSection(
                        label: 'Purpose',
                        options: const [
                          ('all', 'All'),
                          ('invitation', 'Invitation'),
                          ('reminder', 'Reminder'),
                          ('payment_thank_you', 'Payment thank-you'),
                          ('event_thank_you', 'Event thank-you'),
                          ('details_link', 'Details link'),
                          ('custom', 'Custom'),
                        ],
                        selected: _typeFilter,
                        onSelected: (value) =>
                            setState(() => _typeFilter = value),
                      ),
                      const SizedBox(height: 12),
                      if (messages.isEmpty)
                        const EmptyState(
                            icon: Icons.chat_bubble_outline,
                            title: 'No outbound messages yet')
                      else
                        Card(
                          child: Column(
                            children: messages.map((message) {
                              final status =
                                  (message['status'] ?? 'pending').toString();
                              final statusColor = status == 'failed'
                                  ? Colors.red.shade600
                                  : status == 'delivered' || status == 'read'
                                      ? Colors.green.shade700
                                      : status == 'sent'
                                          ? Colors.blue.shade700
                                          : Colors.orange.shade700;
                              final channel =
                                  (message['channel'] ?? '').toString();
                              final type = (message['message_type'] ?? 'custom')
                                  .toString();
                              final date = DateTime.tryParse(
                                      message['created_at']?.toString() ?? '')
                                  ?.toLocal();
                              final dateLabel = date == null
                                  ? 'Date unavailable'
                                  : DateFormat('d MMM yyyy, HH:mm')
                                      .format(date);
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                leading: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: channel == 'whatsapp'
                                      ? Colors.green.withValues(alpha: 0.10)
                                      : Colors.indigo.withValues(alpha: 0.10),
                                  foregroundColor: channel == 'whatsapp'
                                      ? Colors.green.shade700
                                      : Colors.indigo,
                                  child: Icon(
                                      channel == 'whatsapp'
                                          ? Icons.chat_rounded
                                          : Icons.sms_rounded,
                                      size: 20),
                                ),
                                title: Text(
                                  '${message['guest_name'] ?? 'Unknown guest'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_messageTypeLabel(type)} · ${message['template_name']?.toString().isNotEmpty == true ? message['template_name'] : 'No template'}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                          '${message['phone'] ?? ''} · $dateLabel',
                                          style: const TextStyle(
                                              fontSize: 12, color: mutedColor)),
                                    ],
                                  ),
                                ),
                                trailing: StatusBadge(
                                    label: status.toUpperCase(),
                                    color: statusColor),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class BuyMessagesScreen extends StatefulWidget {
  const BuyMessagesScreen(
      {super.key, required this.eventId, required this.eventName});
  final int eventId;
  final String eventName;

  @override
  State<BuyMessagesScreen> createState() => _BuyMessagesScreenState();
}

class _BuyMessagesScreenState extends State<BuyMessagesScreen> {
  Map<String, dynamic>? _info;
  String _channel = 'whatsapp';
  String _network = 'mpesa';
  int _quantity = 100;
  final _phoneCtrl = TextEditingController();
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiClient.instance.buyMessagesInfo(widget.eventId);
      if (mounted) setState(() => _info = res);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final res = await ApiClient.instance.buyMessagesSubmit(widget.eventId, {
        'channel': _channel,
        'quantity': _quantity,
        'network': _network,
        'phone_number': _phoneCtrl.text.trim(),
      });
      if (mounted)
        showSnack(context, (res['message'] ?? 'Submitted').toString());
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final packages = List<int>.from(
        (_info?['packages'] as List? ?? [100, 250, 500, 1000])
            .map((e) => (e as num).toInt()));
    final networks = Map<String, dynamic>.from(
        _info?['networks'] as Map? ?? {'mpesa': 'M-Pesa'});

    return Scaffold(
      appBar: AppBar(title: Text('Buy Messages · ${widget.eventName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                        child: StatCard(
                            label: 'WhatsApp Balance',
                            value: '${_info?['whatsapp_balance'] ?? 0}')),
                    const SizedBox(width: 10),
                    Expanded(
                        child: StatCard(
                            label: 'SMS Balance',
                            value: '${_info?['sms_balance'] ?? 0}')),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                                value: 'whatsapp', label: Text('WhatsApp')),
                            ButtonSegment(
                                value: 'sms', label: Text('Normal SMS')),
                          ],
                          selected: {_channel},
                          onSelectionChanged: (s) =>
                              setState(() => _channel = s.first),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          children: packages
                              .map((qty) => ChoiceChip(
                                    label: Text('$qty msgs'),
                                    selected: _quantity == qty,
                                    onSelected: (_) =>
                                        setState(() => _quantity = qty),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: networks.containsKey(_network)
                              ? _network
                              : networks.keys.first,
                          decoration: const InputDecoration(
                              labelText: 'Mobile Money Network'),
                          items: networks.entries
                              .map((e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value.toString())))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _network = v ?? _network),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                              labelText: 'Mobile Money Number',
                              hintText: '0712 345 678'),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: Text(_submitting
                              ? 'Submitting...'
                              : 'Request Message Top-Up'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class EventClosingScreen extends StatefulWidget {
  const EventClosingScreen(
      {super.key, required this.eventId, required this.eventName});
  final int eventId;
  final String eventName;

  @override
  State<EventClosingScreen> createState() => _EventClosingScreenState();
}

class _EventClosingScreenState extends State<EventClosingScreen> {
  Map<String, dynamic>? _data;
  String _scope = 'invited';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance
          .closingSummary(widget.eventId, scope: _scope);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleClose() async {
    final isClosed = _data?['event_status'] == 'completed';
    final ok = await confirmDialog(
      context,
      title: isClosed ? 'Reopen Event' : 'Close Event',
      message: isClosed
          ? 'Reopen this event and mark it active?'
          : 'Mark this event as closed / completed?',
      confirmLabel: isClosed ? 'Reopen' : 'Close Event',
    );
    if (!ok) return;
    try {
      if (isClosed) {
        await ApiClient.instance.reopenEvent(widget.eventId);
      } else {
        await ApiClient.instance.closeEvent(widget.eventId);
      }
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _sendThankYou(Map<String, dynamic> guest, String channel) async {
    final waTemplates = List<Map<String, dynamic>>.from(
        _data?['whatsapp_templates'] as List? ?? []);
    try {
      final res = await ApiClient.instance
          .sendThankYou(widget.eventId, guest['id'] as int, {
        'channel': channel,
        if (channel == 'whatsapp' && waTemplates.isNotEmpty)
          'template_name': waTemplates.first['name'].toString(),
      });
      if (mounted) showSnack(context, (res['message'] ?? 'Sent').toString());
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guests =
        List<Map<String, dynamic>>.from(_data?['guests'] as List? ?? []);
    final isClosed = _data?['event_status'] == 'completed';
    final canClose = _data?['can_close'] == true;
    final canWa = _data?['can_send_whatsapp'] == true;
    final canSms = _data?['can_send_sms'] == true;

    return Scaffold(
      appBar: AppBar(title: Text('Close & Thank You · ${widget.eventName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isClosed
                          ? [const Color(0xFF52525B), const Color(0xFF71717A)]
                          : [brandColor, const Color(0xFFBE123C)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                              isClosed
                                  ? Icons.lock_outline
                                  : Icons.event_available_rounded,
                              color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isClosed ? 'Event closed' : 'Ready to close',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (canClose)
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor:
                                    isClosed ? inkColor : brandColor,
                              ),
                              onPressed: _toggleClose,
                              child: Text(
                                  isClosed ? 'Reopen Event' : 'Close Event'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isClosed
                            ? 'This event is completed. Reopen it if you need to continue making changes.'
                            : 'Send thank-you messages while the event is still active, then close it when reconciliation is complete.',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (!isClosed && (canWa || canSms)) ...[
                  Text('Send thank-you messages',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE4E4E7)),
                    ),
                    child: Text(
                      'Choose guests below and send an individual thank-you by WhatsApp or SMS. Sent guests are marked with a green status.',
                      style: const TextStyle(fontSize: 12, color: mutedColor),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                _MessageFilterSection(
                  label: 'Guest scope',
                  options: const [
                    ('invited', 'Invited'),
                    ('attended', 'Attended'),
                    ('eligible', 'Eligible'),
                  ],
                  selected: _scope,
                  onSelected: (value) {
                    setState(() => _scope = value);
                    _load();
                  },
                ),
                Text('Guests (${guests.length})',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ...guests.map((guest) {
                  final waSent = guest['whatsapp_thanked'] == true;
                  final smsSent = guest['sms_thanked'] == true;
                  final attended = guest['attended'] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor:
                                  brandColor.withValues(alpha: 0.10),
                              foregroundColor: brandColor,
                              child: Text(
                                (guest['full_name']?.toString() ?? 'G')
                                    .trim()
                                    .substring(0, 1)
                                    .toUpperCase(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(guest['full_name']?.toString() ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 2),
                                  Text(guest['phone_number']?.toString() ?? '',
                                      style: const TextStyle(
                                          fontSize: 12, color: mutedColor)),
                                  const SizedBox(height: 7),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      StatusBadge(
                                        label: attended
                                            ? 'ATTENDED'
                                            : 'NOT RECORDED',
                                        color: attended
                                            ? Colors.green.shade700
                                            : Colors.blueGrey,
                                      ),
                                      if (waSent)
                                        StatusBadge(
                                            label: 'WA SENT',
                                            color: Colors.green.shade700),
                                      if (smsSent)
                                        StatusBadge(
                                            label: 'SMS SENT',
                                            color: Colors.indigo),
                                    ],
                                  ),
                                  if (!isClosed && (canWa || canSms)) ...[
                                    const SizedBox(height: 9),
                                    Wrap(
                                      spacing: 7,
                                      runSpacing: 7,
                                      children: [
                                        if (canWa)
                                          OutlinedButton.icon(
                                            onPressed: waSent
                                                ? null
                                                : () => _sendThankYou(
                                                    guest, 'whatsapp'),
                                            icon: const Icon(
                                                Icons.chat_outlined,
                                                size: 17),
                                            label: Text(
                                                waSent ? 'WA Sent' : 'Send WA'),
                                          ),
                                        if (canSms)
                                          OutlinedButton.icon(
                                            onPressed: smsSent
                                                ? null
                                                : () =>
                                                    _sendThankYou(guest, 'sms'),
                                            icon: const Icon(Icons.sms_outlined,
                                                size: 17),
                                            label: Text(smsSent
                                                ? 'SMS Sent'
                                                : 'Send SMS'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
