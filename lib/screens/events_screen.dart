import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart';
import '../services/api_client.dart';
import '../services/scanner_api.dart';
import '../widgets/ui_kit.dart';
import 'budget_screen.dart';
import 'guests_screen.dart';
import 'invitations_screen.dart';
import 'reports_and_messages_screen.dart';
import 'scanner_screens.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  List<Map<String, dynamic>> _events = [];
  String _status = 'active';
  String _search = '';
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
      final list =
          await ApiClient.instance.events(status: _status, search: _search);
      if (mounted) setState(() => _events = list);
    } on ApiException catch (e) {
      if (e.unauthorized && mounted) {
        navigateToLogin(context, message: e.message);
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateEvent() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EventFormScreen()),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            const Text('Events', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brandColor,
        foregroundColor: Colors.white,
        onPressed: _openCreateEvent,
        icon: const Icon(Icons.add),
        label: const Text('New Event'),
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
                      hintText: 'Search events',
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
                    tooltip: 'Filter events',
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
                        title: 'Filter events',
                        currentValue: _status,
                        options: const [
                          ('active', 'Active', Icons.event_available_rounded),
                          ('closed', 'Closed', Icons.task_alt_rounded),
                          ('draft', 'Draft', Icons.drafts_rounded),
                          ('all', 'All events', Icons.grid_view_rounded),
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
                    : _events.isEmpty
                        ? const EmptyState(
                            icon: Icons.event_busy,
                            title: 'No events found',
                            subtitle:
                                'Tap "New Event" to create your first event.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                              itemCount: _events.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final e = _events[i];
                                final st = (e['status'] ?? 'active').toString();
                                final color = st == 'active'
                                    ? Colors.green.shade700
                                    : st == 'completed'
                                        ? Colors.blueGrey
                                        : Colors.orange.shade700;
                                return Card(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(
                                            builder: (_) => EventDetailScreen(
                                                eventId: e['id'] as int)))
                                        .then((_) => _load()),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: brandColor.withValues(
                                                  alpha: 0.09),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.event_rounded,
                                              color: brandColor,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        e['name']?.toString() ??
                                                            '',
                                                        style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: inkColor,
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    StatusBadge(
                                                        label: st.toUpperCase(),
                                                        color: color),
                                                  ],
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  '${e['event_date'] ?? 'No date'} · ${e['location'] ?? 'Location not set'}',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color: mutedColor),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 12),
                                                Wrap(
                                                  spacing: 12,
                                                  runSpacing: 6,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                        '${e['guests_count'] ?? 0} guests',
                                                        style: const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700)),
                                                    Text(
                                                        formatTzs(
                                                            e['total_collected']
                                                                as num?),
                                                        style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Colors.green
                                                                .shade700)),
                                                    Text(
                                                        'WA ${e['whatsapp_balance'] ?? 0} · SMS ${e['sms_balance'] ?? 0}',
                                                        style: const TextStyle(
                                                            fontSize: 11,
                                                            color: mutedColor)),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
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

class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key, this.existing});

  final Map<String, dynamic>? existing;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  final _locCtrl = TextEditingController();
  final _hallCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _singleMinCtrl = TextEditingController();
  final _doubleMinCtrl = TextEditingController();
  File? _coverFile;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = (e['name'] ?? '').toString();
      _dateCtrl.text = (e['event_date'] ?? '').toString();
      _timeCtrl.text = (e['event_time'] ?? '').toString();
      _locCtrl.text = (e['location'] ?? '').toString();
      _hallCtrl.text = (e['hall'] ?? '').toString();
      _descCtrl.text = (e['description'] ?? '').toString();
      _singleMinCtrl.text = (e['single_card_minimum'] ?? '').toString();
      _doubleMinCtrl.text = (e['double_card_minimum'] ?? '').toString();
    } else {
      _dateCtrl.text = DateTime.now()
          .add(const Duration(days: 30))
          .toIso8601String()
          .substring(0, 10);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dateCtrl.dispose();
    _timeCtrl.dispose();
    _locCtrl.dispose();
    _hallCtrl.dispose();
    _descCtrl.dispose();
    _singleMinCtrl.dispose();
    _doubleMinCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_dateCtrl.text) ??
        DateTime.now().add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      _dateCtrl.text = picked.toIso8601String().substring(0, 10);
    }
  }

  Future<void> _pickCover() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1600);
    if (x != null && mounted) setState(() => _coverFile = File(x.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final fields = {
        'name': _nameCtrl.text.trim(),
        'event_date': _dateCtrl.text.trim(),
        if (_timeCtrl.text.trim().isNotEmpty)
          'event_time': _timeCtrl.text.trim(),
        'location': _locCtrl.text.trim(),
        if (_hallCtrl.text.trim().isNotEmpty) 'hall': _hallCtrl.text.trim(),
        if (_descCtrl.text.trim().isNotEmpty)
          'description': _descCtrl.text.trim(),
        if (_singleMinCtrl.text.trim().isNotEmpty)
          'single_card_minimum': _singleMinCtrl.text.trim(),
        if (_doubleMinCtrl.text.trim().isNotEmpty)
          'double_card_minimum': _doubleMinCtrl.text.trim(),
      };
      if (widget.existing != null) {
        await ApiClient.instance.updateEvent(
            widget.existing!['id'] as int, fields,
            coverImage: _coverFile);
      } else {
        await ApiClient.instance.createEvent(fields, coverImage: _coverFile);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Event' : 'Create Event')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Event Name *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dateCtrl,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                        labelText: 'Event Date *',
                        suffixIcon: Icon(Icons.calendar_today, size: 18)),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _timeCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Time', hintText: '18:00'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locCtrl,
              decoration: const InputDecoration(labelText: 'Location / City *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
                controller: _hallCtrl,
                decoration: const InputDecoration(labelText: 'Hall / Venue')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _singleMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Single Card Min (TZS)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _doubleMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Double Card Min (TZS)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Description / Notes')),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _pickCover,
              icon: const Icon(Icons.image_outlined),
              label: Text(_coverFile != null
                  ? 'Cover selected'
                  : 'Upload Cover Image (Optional)'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving
                  ? 'Saving...'
                  : (isEdit ? 'Save Changes' : 'Create Event')),
            ),
          ],
        ),
      ),
    );
  }
}

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final int eventId;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  Map<String, dynamic>? _event;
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
      final e = await ApiClient.instance.eventDetail(widget.eventId);
      if (mounted) setState(() => _event = e);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addPaymentAccount() async {
    final nameCtrl = TextEditingController();
    final numCtrl = TextEditingController();
    final holderCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Payment Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Account Name (e.g. M-Pesa)')),
            const SizedBox(height: 10),
            TextField(
                controller: numCtrl,
                decoration: const InputDecoration(labelText: 'Payment Number')),
            const SizedBox(height: 10),
            TextField(
                controller: holderCtrl,
                decoration: const InputDecoration(labelText: 'Account Holder')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.instance.addPaymentMethod(widget.eventId, {
        'payment_name': nameCtrl.text.trim(),
        'payment_number': numCtrl.text.trim(),
        'account_holder': holderCtrl.text.trim(),
      });
      if (mounted) showSnack(context, 'Payment account added.');
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deletePaymentAccount(int id) async {
    final ok = await confirmDialog(
      context,
      title: 'Remove Payment Account',
      message: 'Remove this payment account from the event?',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ApiClient.instance.deletePaymentMethod(widget.eventId, id);
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteEvent() async {
    final ok = await confirmDialog(
      context,
      title: 'Delete Event',
      message:
          'Delete this event and all of its guests, payments, and invitations?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ApiClient.instance.deleteEvent(widget.eventId);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = _event;
    final stats = (e?['stats'] as Map?) ?? {};
    final methods =
        List<Map<String, dynamic>>.from(e?['payment_methods'] as List? ?? []);
    final maxMethods = (e?['max_payment_methods'] as num?)?.toInt() ?? 5;

    return Scaffold(
      appBar: AppBar(
        title: Text(e?['name']?.toString() ?? 'Event'),
        actions: [
          if (e != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(
                      builder: (_) => EventFormScreen(existing: e)))
                  .then((v) {
                if (v == true) _load();
              }),
            ),
          if (e?['is_owner'] == true)
            IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _deleteEvent),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetry(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(e!['name']?.toString() ?? '',
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                  StatusBadge(
                                      label: (e['status'] ?? 'active')
                                          .toString()
                                          .toUpperCase(),
                                      color: brandColor),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                  '${e['event_date'] ?? ''} ${e['event_time'] ?? ''} · ${e['hall'] ?? ''} ${e['location'] ?? ''}',
                                  style: const TextStyle(
                                      color: mutedColor, fontSize: 13)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                      child: _MiniMetric('Guests',
                                          '${stats['total_guests'] ?? 0}')),
                                  Expanded(
                                      child: _MiniMetric(
                                          'Collected',
                                          formatTzs(stats['total_collected']
                                              as num?))),
                                  Expanded(
                                      child: _MiniMetric('WA / SMS',
                                          '${e['whatsapp_balance'] ?? 0} / ${e['sms_balance'] ?? 0}')),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Manage Event',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.0,
                        children: [
                          if (e['status'] == 'active')
                            _HubTile(
                              icon: Icons.qr_code_scanner_rounded,
                              label: 'Scan & Check-in',
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(
                                      builder: (_) => CheckInScreen(
                                          event: EventSummary.fromJson(
                                              Map<String, dynamic>.from(e)))))
                                  .then((_) => _load()),
                            ),
                          _HubTile(
                            icon: Icons.people_outline,
                            label: 'Guests & Payments',
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(
                                    builder: (_) => GuestsScreen(
                                        eventId: widget.eventId,
                                        eventName: e['name'].toString())))
                                .then((_) => _load()),
                          ),
                          _HubTile(
                            icon: Icons.mail_outline,
                            label: 'Invitations & Cards',
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(
                                    builder: (_) => InvitationsScreen(
                                        eventId: widget.eventId,
                                        eventName: e['name'].toString())))
                                .then((_) => _load()),
                          ),
                          _HubTile(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Event Budget',
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(
                                    builder: (_) => BudgetScreen(
                                        eventId: widget.eventId,
                                        eventName: e['name'].toString())))
                                .then((_) => _load()),
                          ),
                          _HubTile(
                            icon: Icons.bar_chart_rounded,
                            label: 'Payment Report',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => PaymentReportScreen(
                                      eventId: widget.eventId,
                                      eventName: e['name'].toString())),
                            ),
                          ),
                          _HubTile(
                            icon: Icons.mark_chat_read_outlined,
                            label: 'Message Report',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => MessageReportScreen(
                                      eventId: widget.eventId,
                                      eventName: e['name'].toString())),
                            ),
                          ),
                          _HubTile(
                            icon: Icons.add_shopping_cart_outlined,
                            label: 'Buy Messages',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => BuyMessagesScreen(
                                      eventId: widget.eventId,
                                      eventName: e['name'].toString())),
                            ),
                          ),
                          _HubTile(
                            icon: Icons.celebration_outlined,
                            label: 'Close & Thank You',
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(
                                    builder: (_) => EventClosingScreen(
                                        eventId: widget.eventId,
                                        eventName: e['name'].toString())))
                                .then((_) => _load()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              'Payment Accounts (${methods.length}/$maxMethods)',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          if (methods.length < maxMethods)
                            TextButton.icon(
                                onPressed: _addPaymentAccount,
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add')),
                        ],
                      ),
                      Card(
                        child: methods.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                    'No payment accounts added yet (up to 5).',
                                    style: TextStyle(color: mutedColor)),
                              )
                            : Column(
                                children: methods.asMap().entries.map((entry) {
                                  final m = entry.value;
                                  return ListTile(
                                    dense: true,
                                    leading: CircleAvatar(
                                      radius: 13,
                                      backgroundColor:
                                          brandColor.withValues(alpha: 0.1),
                                      child: Text('${entry.key + 1}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: brandColor)),
                                    ),
                                    title: Text(
                                        '${m['payment_name']}: ${m['payment_number']}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    subtitle: m['account_holder'] != null
                                        ? Text(m['account_holder'].toString())
                                        : null,
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 18, color: mutedColor),
                                      onPressed: () =>
                                          _deletePaymentAccount(m['id'] as int),
                                    ),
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

class _MiniMetric extends StatelessWidget {
  const _MiniMetric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: mutedColor)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: inkColor),
            overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: brandColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13))),
            ],
          ),
        ),
      ),
    );
  }
}
