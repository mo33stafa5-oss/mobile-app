import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Admin: review pending donations, view the receipt, confirm or reject.
class ReviewDonationsScreen extends StatefulWidget {
  const ReviewDonationsScreen({super.key});
  @override
  State<ReviewDonationsScreen> createState() => _ReviewDonationsScreenState();
}

class _ReviewDonationsScreenState extends State<ReviewDonationsScreen> {
  final Set<String> _busy = {};

  Future<void> _act(Donation d, bool confirm) async {
    final repo = context.read<DonationsAdminRepository>();
    setState(() => _busy.add(d.id));
    try {
      confirm ? await repo.confirm(d.id) : await repo.reject(d.id);
    } catch (_) {
      if (mounted) showMsg(context, tr(context, 'error'));
    }
    if (mounted) setState(() => _busy.remove(d.id));
  }

  @override
  Widget build(BuildContext context) {
    final egp = tr(context, 'egp');
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'reviewDonations'), showBack: false, actions: const [SettingsMenu()]),
      body: StreamBody<List<Donation>>(
        stream: context.read<DonationsAdminRepository>().watchPending(),
        builder: (context, list) {
          if (list.isEmpty) return EmptyState(tr(context, 'noPending'));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              for (final d in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          CircleAvatar(
                            backgroundColor: kGreen,
                            child: Text(d.donorName.isEmpty ? '?' : d.donorName.characters.first,
                                style: const TextStyle(color: Colors.white)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(d.donorName, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('${d.campaignTitle} — ${tr(context, d.method == 'instapay' ? 'instapay' : 'vodafoneCash')}',
                                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
                            ]),
                          ),
                          Text('${money(d.amount)} $egp', style: const TextStyle(fontWeight: FontWeight.w900)),
                        ]),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: d.receiptUrl.isEmpty ? null : () => showReceipt(context, d.receiptUrl),
                          child: DashedBox(
                            height: 52,
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              const Icon(Icons.description_outlined, size: 18, color: Color(0xFF8A6A1E)),
                              const SizedBox(width: 6),
                              Text(tr(context, 'viewReceipt'), style: const TextStyle(color: Color(0xFF8A6A1E))),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _busy.contains(d.id) ? null : () => _act(d, true),
                              child: Text(tr(context, 'confirm')),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy.contains(d.id) ? null : () => _act(d, false),
                              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB3261E), side: const BorderSide(color: Color(0xFFB3261E))),
                              child: Text(tr(context, 'reject')),
                            ),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
