import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../widgets/ui_kit.dart';

class _InvitationFilterSection extends StatelessWidget {
  const _InvitationFilterSection({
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

class InvitationsScreen extends StatefulWidget {
  const InvitationsScreen(
      {super.key, required this.eventId, required this.eventName});

  final int eventId;
  final String eventName;

  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends State<InvitationsScreen> {
  Map<String, dynamic>? _data;
  String _search = '';
  String _tab = 'ready';
  String _channelFilter = 'all';
  String _deliveryFilter = 'all';
  String _rsvpFilter = 'all';
  bool _loading = true;
  bool _uploadingTemplate = false;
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
      final res =
          await ApiClient.instance.invitations(widget.eventId, search: _search);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _uploadEventTemplate() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1600);
    if (x == null) return;
    setState(() => _uploadingTemplate = true);
    try {
      final stampName = _data?['stamp_guest_name'] == true;
      final res = await ApiClient.instance.updateCardTemplate(
        widget.eventId,
        templateFile: File(x.path),
        stampGuestName: stampName,
      );
      if (mounted)
        showSnack(context, (res['message'] ?? 'Template updated').toString());
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _uploadingTemplate = false);
    }
  }

  Future<void> _toggleStampName(bool value) async {
    try {
      final res = await ApiClient.instance
          .updateCardTemplate(widget.eventId, stampGuestName: value);
      if (mounted) showSnack(context, (res['message'] ?? 'Updated').toString());
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _sendInvitation(Map<String, dynamic> inv, String channel) async {
    try {
      final res = channel == 'whatsapp'
          ? await ApiClient.instance
              .sendWhatsAppInvitation(widget.eventId, inv['id'] as int)
          : await ApiClient.instance
              .sendSmsInvitation(widget.eventId, inv['id'] as int);
      if (mounted)
        showSnack(context, (res['message'] ?? 'Invitation sent').toString());
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'date unavailable';
    final local = date.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, $hour:$minute';
  }

  String _rsvpLabel(dynamic value) {
    switch (value?.toString()) {
      case 'attending':
        return 'NITAFIKA';
      case 'not_attending':
        return 'SITAFIKA';
      default:
        return 'RSVP PENDING';
    }
  }

  Color _rsvpColor(dynamic value) {
    switch (value?.toString()) {
      case 'attending':
        return Colors.green.shade700;
      case 'not_attending':
        return Colors.red.shade600;
      default:
        return Colors.orange.shade700;
    }
  }

  Future<void> _uploadCustomCard(Map<String, dynamic> inv) async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1600);
    if (x == null) return;
    try {
      await ApiClient.instance
          .uploadGuestCard(widget.eventId, inv['id'] as int, File(x.path));
      if (mounted) showSnack(context, 'Custom card uploaded & stamped.');
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    var list =
        List<Map<String, dynamic>>.from(_data?['invitations'] as List? ?? []);

    if (_tab == 'sent') {
      list = list.where((inv) {
        final sendStatus = (inv['send_status'] ?? 'pending').toString();
        return sendStatus != 'pending';
      }).toList();

      if (_channelFilter == 'whatsapp') {
        list = list
            .where((inv) =>
                inv['latest_whatsapp_status'] != null ||
                inv['whatsapp_sent'] == true ||
                inv['sent_channel'] == 'whatsapp')
            .toList();
      } else if (_channelFilter == 'sms') {
        list = list
            .where((inv) =>
                inv['latest_sms_status'] != null ||
                inv['sms_sent'] == true ||
                inv['sent_channel'] == 'sms')
            .toList();
      }

      if (_channelFilter != 'sms' && _deliveryFilter != 'all') {
        list = list.where((inv) {
          final status = _channelFilter == 'sms'
              ? (inv['latest_sms_status'] ?? inv['send_status'] ?? '')
                  .toString()
              : (inv['latest_whatsapp_status'] ?? inv['send_status'] ?? '')
                  .toString();
          if (_deliveryFilter == 'pending') {
            return status == 'pending' ||
                status == 'queued' ||
                status == 'accepted';
          }
          if (_deliveryFilter == 'sent') {
            return status == 'sent';
          }
          return status == _deliveryFilter;
        }).toList();
      }

      if (_rsvpFilter != 'all') {
        list = list.where((inv) {
          final rsvp = (inv['rsvp_status'] ?? 'pending').toString();
          return rsvp == _rsvpFilter;
        }).toList();
      }
    } else {
      list = list.where((inv) {
        final sendStatus = (inv['send_status'] ?? 'pending').toString();
        return sendStatus == 'pending';
      }).toList();
      if (_rsvpFilter != 'all') {
        list = list.where((inv) {
          final rsvp = (inv['rsvp_status'] ?? 'pending').toString();
          return rsvp == _rsvpFilter;
        }).toList();
      }
    }

    final canWa = _data?['can_send_whatsapp'] == true;
    final canSms = _data?['can_send_sms'] == true;
    final stampName = _data?['stamp_guest_name'] == true;

    return Scaffold(
      appBar: AppBar(title: Text('Invitations · ${widget.eventName}')),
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
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('Event Card Template (Max 500 KB)',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                    'Stamp guest name below QR code',
                                    style: TextStyle(fontSize: 13)),
                                value: stampName,
                                onChanged: _toggleStampName,
                              ),
                              OutlinedButton.icon(
                                onPressed: _uploadingTemplate
                                    ? null
                                    : _uploadEventTemplate,
                                icon: const Icon(Icons.upload_file),
                                label: Text(_uploadingTemplate
                                    ? 'Uploading & Propagating...'
                                    : 'Upload & Propagate Card Template'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                              value: 'ready', label: Text('Ready to Send')),
                          ButtonSegment(
                              value: 'sent', label: Text('Sent Invitations')),
                        ],
                        selected: {_tab},
                        onSelectionChanged: (selection) {
                          setState(() => _tab = selection.first);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search guests',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (value) {
                          _search = value;
                          _load();
                        },
                      ),
                      const SizedBox(height: 10),
                      if (_tab == 'sent') ...[
                        _InvitationFilterSection(
                          label: 'Channel',
                          options: const [
                            ('all', 'All'),
                            ('whatsapp', 'WhatsApp'),
                            ('sms', 'Normal SMS'),
                          ],
                          selected: _channelFilter,
                          onSelected: (value) =>
                              setState(() => _channelFilter = value),
                        ),
                        if (_channelFilter != 'sms')
                          _InvitationFilterSection(
                            label: 'Delivery',
                            options: const [
                              ('all', 'All'),
                              ('sent', 'Sent'),
                              ('delivered', 'Delivered'),
                              ('read', 'Read'),
                              ('pending', 'Pending'),
                              ('failed', 'Failed'),
                            ],
                            selected: _deliveryFilter,
                            onSelected: (value) =>
                                setState(() => _deliveryFilter = value),
                          ),
                        if (_channelFilter != 'sms')
                          _InvitationFilterSection(
                            label: 'RSVP',
                            options: const [
                              ('all', 'All'),
                              ('attending', 'Nitafika'),
                              ('not_attending', 'Sitafika'),
                              ('pending', 'Pending'),
                            ],
                            selected: _rsvpFilter,
                            onSelected: (value) =>
                                setState(() => _rsvpFilter = value),
                          ),
                      ] else
                        _InvitationFilterSection(
                          label: 'RSVP',
                          options: const [
                            ('all', 'All'),
                            ('attending', 'Nitafika'),
                            ('not_attending', 'Sitafika'),
                            ('pending', 'Pending'),
                          ],
                          selected: _rsvpFilter,
                          onSelected: (value) =>
                              setState(() => _rsvpFilter = value),
                        ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyState(
                            icon: Icons.mail_outline,
                            title: 'No invitations found')
                      else
                        ...list.map((inv) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                                inv['guest_name']?.toString() ??
                                                    '',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 15)),
                                          ),
                                          StatusBadge(
                                            label:
                                                (inv['card_type'] ?? 'single')
                                                    .toString()
                                                    .toUpperCase(),
                                            color: inv['card_type'] == 'double'
                                                ? brandColor
                                                : Colors.blueGrey,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '${inv['unique_id'] ?? ''} · ${inv['phone_number'] ?? ''}',
                                        style: const TextStyle(
                                            fontSize: 12, color: mutedColor),
                                      ),
                                      const SizedBox(height: 10),
                                      if (_tab == 'sent') ...[
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            if (_channelFilter == 'sms')
                                              StatusBadge(
                                                label: 'SMS SENT',
                                                color: Colors.indigo,
                                              )
                                            else ...[
                                              if (inv['latest_whatsapp_status'] !=
                                                  null)
                                                StatusBadge(
                                                  label:
                                                      'WA · ${(inv['latest_whatsapp_status'] ?? '').toString().toUpperCase()}',
                                                  color: Colors.green.shade700,
                                                ),
                                              if (inv['latest_sms_status'] !=
                                                  null)
                                                StatusBadge(
                                                  label: 'SMS SENT',
                                                  color: Colors.indigo,
                                                ),
                                              if (_channelFilter != 'sms')
                                                StatusBadge(
                                                  label: _rsvpLabel(
                                                      inv['rsvp_status']),
                                                  color: _rsvpColor(
                                                      inv['rsvp_status']),
                                                ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8F8F9),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            _channelFilter == 'sms'
                                                ? 'Sent ${_formatDate(inv['sent_at'])} · Normal SMS'
                                                : 'Sent ${_formatDate(inv['sent_at'])}${inv['rsvp_responded_at'] != null ? ' · RSVP ${_formatDate(inv['rsvp_responded_at'])}' : ' · Awaiting RSVP'}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: mutedColor),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                      Wrap(
                                        spacing: 6,
                                        children: [
                                          if (canWa)
                                            ActionChip(
                                              avatar: const Icon(
                                                  Icons.chat_outlined,
                                                  size: 16),
                                              label: const Text('Send WA'),
                                              onPressed: () => _sendInvitation(
                                                  inv, 'whatsapp'),
                                            ),
                                          if (canSms)
                                            ActionChip(
                                              avatar: const Icon(
                                                  Icons.sms_outlined,
                                                  size: 16),
                                              label: const Text('Send SMS'),
                                              onPressed: () =>
                                                  _sendInvitation(inv, 'sms'),
                                            ),
                                          ActionChip(
                                            avatar: const Icon(
                                                Icons.image_outlined,
                                                size: 16),
                                            label: const Text('Custom Card'),
                                            onPressed: () =>
                                                _uploadCustomCard(inv),
                                          ),
                                          if (inv['public_url'] != null)
                                            ActionChip(
                                              avatar: const Icon(
                                                  Icons.open_in_new,
                                                  size: 16),
                                              label: const Text('View'),
                                              onPressed: () => launchUrl(
                                                  Uri.parse(inv['public_url']
                                                      .toString()),
                                                  mode: LaunchMode
                                                      .externalApplication),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
    );
  }
}
