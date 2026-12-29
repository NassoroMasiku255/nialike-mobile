import 'package:flutter/material.dart';

import '../main.dart';
import '../services/api_client.dart';
import '../widgets/ui_kit.dart';
import 'events_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpenEvents});

  final VoidCallback onOpenEvents;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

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
      final res = await ApiClient.instance.dashboard();
      if (mounted) setState(() => _data = res);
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

  @override
  Widget build(BuildContext context) {
    final userName = (_data?['user']?['name'] ??
            ApiClient.instance.currentUser?['name'] ??
            'Welcome')
        .toString();
    final stats = (_data?['stats'] as Map?) ?? {};
    final upcoming = List<Map<String, dynamic>>.from(
        _data?['upcoming_events'] as List? ?? []);
    final activity = List<Map<String, dynamic>>.from(
        _data?['recent_activity'] as List? ?? []);

    return Scaffold(
      appBar: AppBar(
        title: Image.asset(
          'assets/logo.png',
          height: 38,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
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
                      Text('Hello, $userName',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: inkColor)),
                      const SizedBox(height: 4),
                      const Text(
                          'Your events, contributions & messaging overview',
                          style: TextStyle(color: mutedColor, fontSize: 13)),
                      const SizedBox(height: 16),
                      LayoutBuilder(builder: (context, gridConstraints) {
                        final crossAxisCount = gridConstraints.maxWidth >= 900
                            ? 4
                            : gridConstraints.maxWidth >= 600
                                ? 3
                                : 2;
                        return GridView.count(
                          crossAxisCount: crossAxisCount,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.55,
                          children: [
                            StatCard(
                              label: 'Active Events',
                              value: '${stats['active_events'] ?? 0}',
                              subtitle: '${stats['total_events'] ?? 0} total',
                              icon: Icons.event_available,
                            ),
                            StatCard(
                              label: 'Total Guests',
                              value:
                                  formatNumber(stats['total_guests'] as num?),
                              subtitle:
                                  '${stats['total_invitations'] ?? 0} invitations',
                              icon: Icons.people_outline,
                              accent: Colors.indigo,
                            ),
                            StatCard(
                              label: 'Collected',
                              value:
                                  formatTzs(stats['total_collected'] as num?),
                              subtitle:
                                  'of ${formatTzs(stats['total_pledged'] as num?)}',
                              icon: Icons.payments_outlined,
                              accent: Colors.green.shade700,
                            ),
                            StatCard(
                              label: 'Msg Balances',
                              value: 'WA ${stats['whatsapp_balance'] ?? 0}',
                              subtitle: 'SMS ${stats['sms_balance'] ?? 0}',
                              icon: Icons.chat_bubble_outline,
                              accent: Colors.teal,
                            ),
                          ],
                        );
                      }),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Upcoming Events',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          TextButton(
                              onPressed: widget.onOpenEvents,
                              child: const Text('See all')),
                        ],
                      ),
                      if (upcoming.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                                'No upcoming active events yet. Create one in the Events tab.',
                                style: TextStyle(color: mutedColor)),
                          ),
                        )
                      else
                        ...upcoming.map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  title: Text(e['name']?.toString() ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  subtitle: Text(
                                      '${e['event_date'] ?? ''} · ${e['location'] ?? ''}\n${e['guests_count'] ?? 0} guests · ${formatTzs(e['total_collected'] as num?)}'),
                                  isThreeLine: true,
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => Navigator.of(context)
                                      .push(MaterialPageRoute(
                                          builder: (_) => EventDetailScreen(
                                              eventId: e['id'] as int)))
                                      .then((_) => _load()),
                                ),
                              ),
                            )),
                      if (activity.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Recent Activity',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: activity.take(8).map((a) {
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.history,
                                    size: 18, color: mutedColor),
                                title: Text(a['description']?.toString() ?? '',
                                    style: const TextStyle(fontSize: 13)),
                                subtitle: Text(
                                    a['event_name']?.toString() ?? '',
                                    style: const TextStyle(
                                        fontSize: 11, color: mutedColor)),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
