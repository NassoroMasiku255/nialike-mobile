import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../services/api_client.dart';
import '../services/scanner_api.dart';

const _green = Color(0xFF16A34A);
const _amber = Color(0xFFD97706);
const _red = Color(0xFFDC2626);

/// Verifies [code] and shows the guest. Returns true when the guest was checked in.
Future<bool> verifyAndShowGuest(BuildContext context,
    {required int eventId, required String code}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _GuestSheet(eventId: eventId, code: code),
  );
  return result ?? false;
}

class _GuestSheet extends StatefulWidget {
  const _GuestSheet({required this.eventId, required this.code});

  final int eventId;
  final String code;

  @override
  State<_GuestSheet> createState() => _GuestSheetState();
}

class _GuestSheetState extends State<_GuestSheet> {
  ScanResult? _result;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify() async {
    setState(() {
      _error = null;
      _result = null;
    });
    try {
      final result =
          await ScannerApi.instance.verify(widget.eventId, widget.code);
      _feedback(result.status);
      if (mounted) setState(() => _result = result);
    } on ApiException catch (e) {
      HapticFeedback.heavyImpact();
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _checkIn() async {
    setState(() => _busy = true);
    try {
      final result = await ScannerApi.instance
          .checkIn(widget.eventId, _result!.guest!.invitationId);
      _feedback(result.status);
      if (!mounted) return;
      setState(() => _result = result);
      if (result.status == 'checked_in') {
        await Future.delayed(const Duration(milliseconds: 900));
        if (mounted) Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      HapticFeedback.heavyImpact();
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _feedback(String status) {
    if (status == 'valid' || status == 'checked_in') {
      HapticFeedback.mediumImpact();
      SystemSound.play(SystemSoundType.click);
    } else {
      HapticFeedback.heavyImpact();
      Future.delayed(
          const Duration(milliseconds: 150), HapticFeedback.heavyImpact);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: const Color(0xFFE4E4E7),
                      borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              ..._errorView()
            else if (_result == null)
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()))
            else
              ..._resultView(_result!),
          ]),
    );
  }

  List<Widget> _errorView() => [
        _Banner(
            color: _red,
            icon: Icons.error_outline,
            title: 'Could not check',
            subtitle: _error!),
        const SizedBox(height: 16),
        FilledButton(onPressed: _verify, child: const Text('Try again')),
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Close')),
      ];

  List<Widget> _resultView(ScanResult result) {
    final guest = result.guest;

    if (result.status == 'not_found' || guest == null) {
      return [
        _Banner(
            color: _red,
            icon: Icons.cancel_outlined,
            title: 'Guest not found',
            subtitle:
                'No guest with ID "${widget.code}" is invited to this event.'),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Scan next')),
      ];
    }

    final time = guest.checkedInAt == null
        ? ''
        : DateFormat('HH:mm, d MMM').format(guest.checkedInAt!);
    final banner = switch (result.status) {
      'checked_in' => const _Banner(
          color: _green,
          icon: Icons.check_circle,
          title: 'Checked in',
          subtitle: 'Welcome the guest in.'),
      'already_checked_in' => _Banner(
          color: _red,
          icon: Icons.warning_amber_rounded,
          title: 'Already checked in',
          subtitle: 'This card was used at $time.'),
      _ => guest.qualifies
          ? const _Banner(
              color: _green,
              icon: Icons.verified,
              title: 'Valid invitation',
              subtitle: 'Confirm the guest and mark attended.')
          : const _Banner(
              color: _amber,
              icon: Icons.info_outline,
              title: 'Valid, but payment is low',
              subtitle: 'Paid amount is below the card minimum.'),
    };

    return [
      banner,
      const SizedBox(height: 18),
      Row(children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: const Color(0xFFFFF1F2),
          child: Text(
              guest.name.trim().isEmpty
                  ? '?'
                  : guest.name.trim().characters.first.toUpperCase(),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFE11D48))),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(guest.name,
                style:
                    const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(guest.uniqueId,
                style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF71717A),
                    letterSpacing: 0.5)),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(
            child: _Tile(
                label: 'Card',
                value: guest.cardType.toUpperCase(),
                highlight: guest.cardType == 'double')),
        const SizedBox(width: 10),
        Expanded(child: _Tile(label: 'People', value: '${guest.people}')),
        const SizedBox(width: 10),
        Expanded(
            child: _Tile(
                label: 'Table',
                value: guest.tableNumber?.isNotEmpty == true
                    ? guest.tableNumber!
                    : '-')),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _Tile(label: 'Paid', value: _money(guest.paidAmount))),
        const SizedBox(width: 10),
        Expanded(
            child: _Tile(
                label: 'Balance',
                value: _money(guest.balance),
                warn: guest.balance > 0)),
      ]),
      if (guest.category?.isNotEmpty == true) ...[
        const SizedBox(height: 10),
        _Tile(label: 'Category', value: guest.category!),
      ],
      const SizedBox(height: 20),
      if (result.status == 'valid')
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _green),
          onPressed: _busy ? null : _checkIn,
          icon: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white))
              : const Icon(Icons.how_to_reg),
          label: Text(_busy ? 'Saving...' : 'Mark attended'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context, result.status == 'checked_in'),
        child: Text(result.status == 'valid' ? 'Cancel' : 'Scan next'),
      ),
    ];
  }

  String _money(double value) =>
      '${NumberFormat.decimalPattern().format(value)} TZS';
}

class _Banner extends StatelessWidget {
  const _Banner(
      {required this.color,
      required this.icon,
      required this.title,
      required this.subtitle});

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(icon, color: color, size: 34),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    color: color, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: Color(0xFF3F3F46))),
          ]),
        ),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.label,
      required this.value,
      this.highlight = false,
      this.warn = false});

  final String label;
  final String value;
  final bool highlight;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFF1F2) : const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF71717A))),
        const SizedBox(height: 2),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: highlight
                  ? const Color(0xFFBE123C)
                  : (warn ? _amber : const Color(0xFF18181B)),
            )),
      ]),
    );
  }
}
