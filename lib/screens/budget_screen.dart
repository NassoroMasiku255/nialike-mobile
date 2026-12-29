import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../widgets/ui_kit.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key, required this.eventId, required this.eventName});

  final int eventId;
  final String eventName;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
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
      final res = await ApiClient.instance.budget(widget.eventId);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openItemForm({Map<String, dynamic>? existing}) async {
    final categories = List<String>.from(_data?['categories'] as List? ?? ['Venue', 'Catering', 'Other']);
    String category = existing?['category']?.toString() ?? categories.first;
    if (!categories.contains(category)) category = categories.first;

    final serviceCtrl = TextEditingController(text: existing?['service_name']?.toString() ?? '');
    final vendorCtrl = TextEditingController(text: existing?['vendor_name']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: existing?['vendor_phone']?.toString() ?? '');
    final totalCtrl = TextEditingController(text: existing?['total_price']?.toString() ?? '');
    final paidCtrl = TextEditingController(text: existing?['paid_amount']?.toString() ?? '0');

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add Budget Service' : 'Edit Budget Service', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setS(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                TextField(controller: serviceCtrl, decoration: const InputDecoration(labelText: 'Service Name *')),
                const SizedBox(height: 10),
                TextField(controller: vendorCtrl, decoration: const InputDecoration(labelText: 'Vendor Name')),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Vendor Phone')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: totalCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Price *'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Paid Amount'))),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    try {
                      final payload = {
                        'category': category,
                        'service_name': serviceCtrl.text.trim(),
                        'vendor_name': vendorCtrl.text.trim().isEmpty ? null : vendorCtrl.text.trim(),
                        'vendor_phone': phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                        'total_price': double.tryParse(totalCtrl.text.trim()) ?? 0,
                        'paid_amount': double.tryParse(paidCtrl.text.trim()) ?? 0,
                      };
                      if (existing == null) {
                        await ApiClient.instance.addBudgetItem(widget.eventId, payload);
                      } else {
                        await ApiClient.instance.updateBudgetItem(widget.eventId, existing['id'] as int, payload);
                      }
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) showSnack(ctx, e.toString(), isError: true);
                    }
                  },
                  child: Text(existing == null ? 'Add Service' : 'Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _deleteItem(int id) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete Budget Item',
      message: 'Remove this service from your event budget?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ApiClient.instance.deleteBudgetItem(widget.eventId, id);
      _load();
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = (_data?['summary'] as Map?) ?? {};
    final items = List<Map<String, dynamic>>.from(_data?['items'] as List? ?? []);

    return Scaffold(
      appBar: AppBar(title: Text('Budget · ${widget.eventName}')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brandColor,
        foregroundColor: Colors.white,
        onPressed: () => _openItemForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Service'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetry(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.6,
                        children: [
                          StatCard(label: 'Total Budget', value: formatTzs(summary['total_budget'] as num?)),
                          StatCard(label: 'Paid Vendors', value: formatTzs(summary['total_paid'] as num?), accent: Colors.green.shade700),
                          StatCard(label: 'Vendor Balance', value: formatTzs(summary['outstanding'] as num?), accent: Colors.orange.shade700),
                          StatCard(label: 'Funding Gap', value: formatTzs(summary['funding_gap'] as num?), accent: Colors.red.shade600),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('Budget Services', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      if (items.isEmpty)
                        const EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'No budget items yet')
                      else
                        ...items.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: ListTile(
                                  title: Text('${item['service_name']} (${item['category']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(
                                    '${item['vendor_name'] ?? 'No vendor'}\nPaid ${formatTzs(item['paid_amount'] as num?)} / ${formatTzs(item['total_price'] as num?)}',
                                  ),
                                  isThreeLine: true,
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (v) {
                                      if (v == 'edit') _openItemForm(existing: item);
                                      if (v == 'delete') _deleteItem(item['id'] as int);
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                                      PopupMenuItem(value: 'delete', child: Text('Delete')),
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
