import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../main.dart';
import '../services/api_client.dart';
import '../services/scanner_api.dart';
import '../widgets/guest_sheet.dart';
import '../widgets/ui_kit.dart';

const _heroGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFB4570), Color(0xFFE11D48), Color(0xFF9F1239)],
);

/// Scan tab: the active events this user can check guests in to.
class ScannerHomeScreen extends StatefulWidget {
  const ScannerHomeScreen({super.key, required this.active});

  final bool active;

  @override
  State<ScannerHomeScreen> createState() => _ScannerHomeScreenState();
}

class _ScannerHomeScreenState extends State<ScannerHomeScreen> {
  List<EventSummary>? _events;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.active) _load();
  }

  @override
  void didUpdateWidget(ScannerHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _load();
  }

  Future<void> _load() async {
    try {
      final events = await ScannerApi.instance.events();
      if (!mounted) return;
      final openOnly = events.length == 1 && _events == null && widget.active;
      setState(() {
        _events = events;
        _error = null;
      });
      if (openOnly) _open(events.first);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) return navigateToLogin(context, message: e.message);
      setState(() => _error = e.message);
    }
  }

  void _open(EventSummary event) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CheckInScreen(event: event)))
        .then((_) {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final events = _events;

    return Scaffold(
      appBar: AppBar(
          title: const Text('Check-in Scanner',
              style: TextStyle(fontWeight: FontWeight.w700))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const Text('Choose an active event to scan guests in',
                style: TextStyle(color: mutedColor)),
            const SizedBox(height: 16),
            if (_error != null)
              ErrorRetry(message: _error!, onRetry: _load)
            else if (events == null)
              const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()))
            else if (events.isEmpty)
              const EmptyState(
                icon: Icons.event_busy,
                title: 'No active events',
                subtitle:
                    'Create an event, or ask the organiser to add you and set the event to Active.',
              )
            else
              ...events.map((event) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _EventProgressCard(
                        event: event, onTap: () => _open(event)),
                  )),
          ],
        ),
      ),
    );
  }
}

class _EventProgressCard extends StatelessWidget {
  const _EventProgressCard({required this.event, this.onTap});

  final EventSummary event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = event.eventDate == null
        ? ''
        : DateFormat('EEE, d MMM yyyy').format(event.eventDate!);
    final progress = event.totalCount == 0
        ? 0.0
        : (event.checkedInCount / event.totalCount).clamp(0.0, 1.0);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: _heroGradient,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: brandColor.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(
                          [
                            if (date.isNotEmpty) date,
                            if (event.location?.isNotEmpty == true)
                              event.location!,
                          ].join(' · '),
                          style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 14),
                      Text(
                          '${event.checkedInCount} of ${event.totalCount} guests checked in',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ]),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 68,
                height: 68,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                  Center(
                    child: Text('${(progress * 100).round()}%',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// One event's check-in desk: scan, type a guest ID, and see recent arrivals.
class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key, required this.event});

  final EventSummary event;

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  late EventSummary _event = widget.event;
  List<CheckIn> _recent = [];
  bool _loading = true;
  String? _error;
  final _manual = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    try {
      final (event, recent) = await ScannerApi.instance.event(widget.event.id);
      if (!mounted) return;
      setState(() {
        _event = event;
        _recent = recent;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) return navigateToLogin(context, message: e.message);
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scan() async {
    final permission = await Permission.camera.request();
    if (!mounted) return;
    if (!permission.isGranted) {
      if (permission.isPermanentlyDenied || permission.isRestricted) {
        final openSettings = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Camera access is blocked'),
            content: const Text(
              'Allow camera access for NiaLike in your device settings, then return and tap Scan QR code again.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Not now'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Open settings'),
              ),
            ],
          ),
        );
        if (openSettings == true) await openAppSettings();
      } else {
        showSnack(context,
            'Camera permission is needed to scan QR codes. You can still enter the guest ID manually.',
            isError: true);
      }
      return;
    }

    await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ScannerCameraScreen(event: _event)));
    _load();
  }

  Future<void> _manualCheck() async {
    final code = _manual.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    final checkedIn =
        await verifyAndShowGuest(context, eventId: _event.id, code: code);
    if (!mounted) return;
    if (checkedIn) _manual.clear();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Guest check-in')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _EventProgressCard(event: _event),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Color(0xFFBE123C))),
            ],
            const SizedBox(height: 18),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _scan,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        gradient: _heroGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: brandColor.withValues(alpha: 0.35),
                              blurRadius: 22,
                              spreadRadius: 2),
                        ],
                      ),
                      child: const Icon(Icons.qr_code_scanner_rounded,
                          size: 42, color: Colors.white),
                    ),
                    const SizedBox(height: 14),
                    const Text('Scan QR code',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    const Text('Tap to open the camera',
                        style: TextStyle(color: mutedColor, fontSize: 13)),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('No card or phone? Enter the guest ID',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      const Text(
                          'Full ID like G2-ABCD1234, or only the last part ABCD1234.',
                          style: TextStyle(color: mutedColor, fontSize: 13)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _manual,
                            textCapitalization: TextCapitalization.characters,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _manualCheck(),
                            decoration: const InputDecoration(
                                hintText: 'Guest ID',
                                prefixIcon: Icon(Icons.badge_outlined)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(80, 50)),
                          onPressed: _manualCheck,
                          child: const Text('Check'),
                        ),
                      ]),
                    ]),
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              const Expanded(
                  child: Text('Recent check-ins',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700))),
              if (_loading)
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2)),
            ]),
            const SizedBox(height: 8),
            if (!_loading && _recent.isEmpty)
              const EmptyState(
                  icon: Icons.how_to_reg_outlined,
                  title: 'No guest has checked in yet.'),
            ..._recent.map((c) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFDCFCE7),
                      child: Icon(Icons.check, color: Color(0xFF16A34A)),
                    ),
                    title: Text(c.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle:
                        Text('${c.uniqueId} · ${c.cardType.toUpperCase()}'),
                    trailing: Text(
                        c.checkedInAt == null
                            ? ''
                            : DateFormat('HH:mm').format(c.checkedInAt!),
                        style: const TextStyle(color: mutedColor)),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class ScannerCameraScreen extends StatefulWidget {
  const ScannerCameraScreen({super.key, required this.event});

  final EventSummary event;

  @override
  State<ScannerCameraScreen> createState() => _ScannerCameraScreenState();
}

class _ScannerCameraScreenState extends State<ScannerCameraScreen>
    with SingleTickerProviderStateMixin {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
  );
  late final _laser = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);
  bool _handling = false;
  int _checkedInHere = 0;

  @override
  void dispose() {
    _laser.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) return;
    final code =
        capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (code == null || code.trim().isEmpty) return;

    _handling = true;
    await _controller.stop();
    if (!mounted) return;

    final checkedIn =
        await verifyAndShowGuest(context, eventId: widget.event.id, code: code);
    if (!mounted) return;
    if (checkedIn) setState(() => _checkedInHere++);

    await _controller.start();
    _handling = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(widget.event.name, overflow: TextOverflow.ellipsis),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) => IconButton(
              tooltip: 'Torch',
              icon: Icon(state.torchState == TorchState.on
                  ? Icons.flash_on
                  : Icons.flash_off),
              onPressed: () => _controller.toggleTorch(),
            ),
          ),
          IconButton(
            tooltip: 'Switch camera',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(fit: StackFit.expand, children: [
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
          errorBuilder: (context, error) => _CameraError(
            error: error,
            onRetry: _retryCamera,
            onOpenSettings: openAppSettings,
          ),
        ),
        ValueListenableBuilder<MobileScannerState>(
          valueListenable: _controller,
          builder: (context, state, child) =>
              state.error == null ? child! : const SizedBox.shrink(),
          child: Stack(fit: StackFit.expand, children: [
            IgnorePointer(
                child: CustomPaint(painter: ScanFramePainter(_laser))),
            Positioned(
              left: 24,
              right: 24,
              bottom: 40,
              child: SafeArea(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Point the camera at the QR code on the card',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                    if (_checkedInHere > 0) ...[
                      const SizedBox(height: 8),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.check_circle,
                            color: Color(0xFF4ADE80), size: 18),
                        const SizedBox(width: 6),
                        Text('$_checkedInHere checked in this session',
                            style: const TextStyle(color: Colors.white)),
                      ]),
                    ],
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Future<void> _retryCamera() async {
    try {
      await _controller.start();
    } on MobileScannerException {
      // The scanner error view remains available with a manual check-in fallback.
    }
  }
}

/// Dims everything outside the scan window and sweeps a laser line inside it.
class ScanFramePainter extends CustomPainter {
  ScanFramePainter(this.laser) : super(repaint: laser);

  final Animation<double> laser;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.shortestSide * 0.72,
      height: size.shortestSide * 0.72,
    );
    final window = RRect.fromRectAndRadius(rect, const Radius.circular(28));

    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(window),
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    canvas.save();
    final arm = rect.width * 0.2;
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight
    ]) {
      canvas.save();
      canvas.clipRect(
          Rect.fromCenter(center: corner, width: arm * 2, height: arm * 2));
      canvas.drawRRect(
        window,
        Paint()
          ..color = brandColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
      canvas.restore();
    }
    canvas.restore();

    final y = rect.top + 20 + (rect.height - 40) * laser.value;
    final line =
        Rect.fromLTRB(rect.left + 18, y - 1.5, rect.right - 18, y + 1.5);
    canvas.drawRect(
      line,
      Paint()
        ..shader = LinearGradient(colors: [
          brandColor.withValues(alpha: 0),
          const Color(0xFFFB7185),
          brandColor.withValues(alpha: 0),
        ]).createShader(line),
    );
  }

  @override
  bool shouldRepaint(ScanFramePainter oldDelegate) =>
      oldDelegate.laser != laser;
}

class _CameraError extends StatelessWidget {
  const _CameraError({
    required this.error,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final MobileScannerException error;
  final VoidCallback onRetry;
  final Future<bool> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.no_photography_outlined,
            color: Colors.white70, size: 56),
        const SizedBox(height: 16),
        Text(
          denied
              ? 'Camera permission is off. Allow camera access for NiaLike in your phone settings, or go back and enter the guest ID.'
              : 'The camera could not start. Go back and enter the guest ID instead.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          'Camera error: ${error.errorCode.name}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        if (error.errorDetails?.message case final message?
            when message.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
        const SizedBox(height: 18),
        if (denied)
          OutlinedButton.icon(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Open app settings'),
          ),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry camera'),
        ),
      ]),
    );
  }
}
