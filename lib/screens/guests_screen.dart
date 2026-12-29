import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../widgets/ui_kit.dart';

class GuestsScreen extends StatefulWidget {
  const GuestsScreen(
      {super.key, required this.eventId, required this.eventName});

  final int eventId;
  final String eventName;

  @override
  State<GuestsScreen> createState() => _GuestsScreenState();
}

class _GuestsScreenState extends State<GuestsScreen> {
  Map<String, dynamic>? _data;
  String _search = '';
  String _status = 'all';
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
      final res = await ApiClient.instance
          .guests(widget.eventId, search: _search, paymentStatus: _status);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openGuestForm({Map<String, dynamic>? existing}) async {
    final nameCtrl =
        TextEditingController(text: existing?['full_name']?.toString() ?? '');
    final phoneCtrl = TextEditingController(
        text: existing?['phone_number']?.toString() ?? '');
    final pledgedCtrl = TextEditingController(
        text: existing?['amount_contributed']?.toString() ?? '');
    final paidCtrl = TextEditingController(
        text: existing == null ? '' : existing['paid_amount'].toString());
    final catCtrl =
        TextEditingController(text: existing?['category']?.toString() ?? '');
    final tableCtrl = TextEditingController(
        text: existing?['table_number']?.toString() ?? '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existing == null ? 'Add Guest' : 'Edit Guest',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *')),
              const SizedBox(height: 10),
              TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(labelText: 'Phone Number *')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: pledgedCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Pledged (TZS)'))),
                  if (existing == null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                        child: TextField(
                            controller: paidCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Initial Paid'))),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: catCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Category'))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: TextField(
                          controller: tableCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Table #'))),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  try {
                    final payload = {
                      'full_name': nameCtrl.text.trim(),
                      'phone_number': phoneCtrl.text.trim(),
                      'amount_contributed':
                          double.tryParse(pledgedCtrl.text.trim()) ?? 0,
                      if (existing == null)
                        'paid_amount':
                            double.tryParse(paidCtrl.text.trim()) ?? 0,
                      'category': catCtrl.text.trim().isEmpty
                          ? null
                          : catCtrl.text.trim(),
                      'table_number': tableCtrl.text.trim().isEmpty
                          ? null
                          : tableCtrl.text.trim(),
                    };
                    if (existing == null) {
                      await ApiClient.instance
                          .createGuest(widget.eventId, payload);
                    } else {
                      await ApiClient.instance.updateGuest(
                          widget.eventId, existing['id'] as int, payload);
                    }
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (ctx.mounted)
                      showSnack(ctx, e.toString(), isError: true);
                  }
                },
                child: Text(existing == null ? 'Add Guest' : 'Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _recordPayment(Map<String, dynamic> guest) async {
    final amtCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    String method = 'mobile_money';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Record Payment · ${guest['full_name']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Amount (TZS) *')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: method,
                decoration: const InputDecoration(labelText: 'Method'),
                items: const [
                  DropdownMenuItem(
                      value: 'mobile_money', child: Text('Mobile Money')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'bank', child: Text('Bank')),
                  DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) => setS(() => method = v ?? 'mobile_money'),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: refCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Reference (Optional)')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.instance
          .recordPayment(widget.eventId, guest['id'] as int, {
        'amount': double.tryParse(amtCtrl.text.trim()) ?? 0,
        'method': method,
        'reference': refCtrl.text.trim().isEmpty ? null : refCtrl.text.trim(),
      });
      if (mounted) showSnack(context, 'Payment recorded.');
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _sendMessage(Map<String, dynamic> guest) async {
    final canWa = _data?['can_send_whatsapp'] == true;
    final canSms = _data?['can_send_sms'] == true;
    if (!canWa && !canSms) {
      showSnack(
          context, 'You do not have permission to send messages on this event.',
          isError: true);
      return;
    }

    final waTemplates = List<Map<String, dynamic>>.from(
        _data?['whatsapp_templates'] as List? ?? []);
    final smsTemplates =
        List<Map<String, dynamic>>.from(_data?['sms_templates'] as List? ?? []);

    String channel = canWa ? 'whatsapp' : 'sms';
    String? waTemplateName =
        waTemplates.isNotEmpty ? waTemplates.first['name'].toString() : null;
    int? smsTemplateId =
        smsTemplates.isNotEmpty ? smsTemplates.first['id'] as int : null;

    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Message ${guest['full_name']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: [
                  if (canWa)
                    const ButtonSegment(
                        value: 'whatsapp', label: Text('WhatsApp')),
                  if (canSms)
                    const ButtonSegment(
                        value: 'sms', label: Text('Normal SMS')),
                ],
                selected: {channel},
                onSelectionChanged: (s) => setS(() => channel = s.first),
              ),
              const SizedBox(height: 14),
              if (channel == 'whatsapp' && waTemplates.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: waTemplateName,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'WhatsApp Template'),
                  items: waTemplates
                      .map((t) => DropdownMenuItem(
                          value: t['name'].toString(),
                          child: Text('${t['name']} (${t['language']})')))
                      .toList(),
                  onChanged: (v) => setS(() => waTemplateName = v),
                ),
              if (channel == 'sms' && smsTemplates.isNotEmpty)
                DropdownButtonFormField<int>(
                  value: smsTemplateId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'SMS Template'),
                  items: smsTemplates
                      .map((t) => DropdownMenuItem(
                          value: t['id'] as int, child: Text('${t['label']}')))
                      .toList(),
                  onChanged: (v) => setS(() => smsTemplateId = v),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
    if (send != true) return;
    try {
      final res = await ApiClient.instance
          .sendGuestMessage(widget.eventId, guest['id'] as int, {
        'channel': channel,
        if (channel == 'whatsapp' && waTemplateName != null)
          'template_name': waTemplateName,
        if (channel == 'sms' && smsTemplateId != null)
          'sms_template_id': smsTemplateId,
      });
      if (mounted) showSnack(context, (res['message'] ?? 'Sent').toString());
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteGuest(Map<String, dynamic> guest) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete Guest',
      message: 'Remove ${guest['full_name']} from this event?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ApiClient.instance.deleteGuest(widget.eventId, guest['id'] as int);
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guests =
        List<Map<String, dynamic>>.from(_data?['guests'] as List? ?? []);
    final canMsg =
        _data?['can_send_whatsapp'] == true || _data?['can_send_sms'] == true;

    return Scaffold(
      appBar: AppBar(title: Text('Guests · ${widget.eventName}')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brandColor,
        foregroundColor: Colors.white,
        onPressed: () => _openGuestForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Guest'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search guests',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) {
                      _search = value;
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 52,
                  height: 52,
                  child: IconButton.filledTonal(
                    tooltip: 'Filter payment status',
                    style: IconButton.styleFrom(
                      backgroundColor: _status == 'all'
                          ? Colors.white
                          : brandColor.withValues(alpha: 0.12),
                      foregroundColor:
                          _status == 'all' ? mutedColor : brandColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE4E4E7)),
                      ),
                    ),
                    onPressed: () async {
                      final selected = await showFilterPicker(
                        context,
                        title: 'Payment status',
                        currentValue: _status,
                        options: const [
                          ('all', 'All guests', Icons.groups_2_rounded),
                          ('paid', 'Paid', Icons.check_circle_rounded),
                          (
                            'partial',
                            'Partial payment',
                            Icons.pie_chart_outline_rounded
                          ),
                          ('unpaid', 'Unpaid', Icons.cancel_outlined),
                        ],
                      );
                      if (selected != null && selected != _status) {
                        setState(() => _status = selected);
                        _load();
                      }
                    },
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.tune_rounded),
                        if (_status != 'all')
                          Positioned(
                            right: -3,
                            top: -3,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: brandColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ErrorRetry(message: _error!, onRetry: _load)
                    : guests.isEmpty
                        ? const EmptyState(
                            icon: Icons.people_outline,
                            title: 'No guests yet',
                            subtitle:
                                'Tap "Add Guest" to start building your guest list.')
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                              itemCount: guests.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final g = guests[i];
                                final pst = (g['payment_status'] ?? 'unpaid')
                                    .toString();
                                final color = pst == 'paid' || pst == 'overpaid'
                                    ? Colors.green.shade700
                                    : pst == 'partial'
                                        ? Colors.orange.shade700
                                        : Colors.red.shade600;
                                return Card(
                                  clipBehavior: Clip.antiAlias,
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            CircleAvatar(
                                              radius: 20,
                                              backgroundColor: brandColor
                                                  .withValues(alpha: 0.10),
                                              foregroundColor: brandColor,
                                              child: Text(
                                                (g['full_name']?.toString() ??
                                                        'G')
                                                    .trim()
                                                    .substring(0, 1)
                                                    .toUpperCase(),
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w800),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    g['full_name']
                                                            ?.toString() ??
                                                        '',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 15),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                      '${g['phone_number'] ?? ''} · ${g['unique_id'] ?? ''}',
                                                      style: const TextStyle(
                                                          fontSize: 12,
                                                          color: mutedColor)),
                                                ],
                                              ),
                                            ),
                                            StatusBadge(
                                                label: pst.toUpperCase(),
                                                color: color),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 9),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8F8F9),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Paid ${formatTzs(g['paid_amount'] as num?)} / Pledged ${formatTzs(g['amount_contributed'] as num?)}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            ActionChip(
                                              avatar: const Icon(
                                                  Icons.payments_outlined,
                                                  size: 16),
                                              label: const Text('Pay'),
                                              onPressed: () =>
                                                  _recordPayment(g),
                                            ),
                                            if (canMsg)
                                              ActionChip(
                                                avatar: const Icon(
                                                    Icons.send_outlined,
                                                    size: 16),
                                                label: const Text('Message'),
                                                onPressed: () =>
                                                    _sendMessage(g),
                                              ),
                                            ActionChip(
                                              avatar: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 16),
                                              label: const Text('Edit'),
                                              onPressed: () =>
                                                  _openGuestForm(existing: g),
                                            ),
                                            ActionChip(
                                              avatar: const Icon(
                                                  Icons.delete_outline,
                                                  size: 16),
                                              label: const Text('Delete'),
                                              onPressed: () => _deleteGuest(g),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
