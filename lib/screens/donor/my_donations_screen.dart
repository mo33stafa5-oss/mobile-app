import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';
import 'receipt_sheet.dart';

/// "My donations": every campaign the donor gave to, with each donation and its status.
class MyDonationsScreen extends StatelessWidget {
  const MyDonationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthService>().currentUser!.uid;
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'myDonations'), showBack: false, actions: const [SettingsMenu()]),
      body: StreamBody<List<Donation>>(
        stream: context.read<DonationsRepository>().watchMine(uid),
        builder: (context, list) {
          final total = list.where((d) => d.status == 'confirmed').fold<int>(0, (a, d) => a + d.amount);
          final egp = tr(context, 'egp');

          // Group by campaign, newest campaign activity first (list is already newest first).
          final groups = <String, List<Donation>>{};
          for (final d in list) {
            groups.putIfAbsent(d.campaignId, () => []).add(d);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: kTealGradient, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${money(total)} $egp',
                      style: const TextStyle(color: kGoldLight, fontSize: 30, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(tr(context, 'totalConfirmed'), style: const TextStyle(color: Colors.white)),
                ]),
              ),
              const SizedBox(height: 14),
              if (list.isEmpty) EmptyState(tr(context, 'noDonations')),
              for (final entry in groups.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _CampaignGroup(donations: entry.value),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CampaignGroup extends StatelessWidget {
  final List<Donation> donations;
  const _CampaignGroup({required this.donations});

  @override
  Widget build(BuildContext context) {
    final egp = tr(context, 'egp');
    final title = donations.first.campaignTitle.isEmpty ? '-' : donations.first.campaignTitle;
    final confirmed = donations.where((d) => d.status == 'confirmed').fold<int>(0, (a, d) => a + d.amount);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconCircle(Icons.volunteer_activism_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text('${donations.length} ${tr(context, 'donationsCount')} · ${tr(context, 'confirmed')}: ${money(confirmed)} $egp',
                    style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ]),
            ),
          ]),
          const Divider(height: 20, color: Color(0xFFEDE6D3)),
          for (final d in donations)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                _icon(d.status),
                const SizedBox(width: 10),
                Expanded(child: Text('${money(d.amount)} $egp', style: const TextStyle(fontWeight: FontWeight.w700))),
                if (d.status == 'confirmed')
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: InkWell(
                      onTap: () => showDonationReceipt(context, d),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(border: Border.all(color: kGold), borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.receipt_long, size: 14, color: kGreen),
                          const SizedBox(width: 4),
                          Text(tr(context, 'openReceipt'), style: const TextStyle(color: kGreen, fontWeight: FontWeight.w800, fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
                _StatusPill(d.status),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _icon(String s) => Icon(
        switch (s) {
          'confirmed' => Icons.check_circle,
          'rejected' => Icons.cancel,
          _ => Icons.access_time_filled,
        },
        size: 20,
        color: switch (s) {
          'confirmed' => const Color(0xFF1F6B3A),
          'rejected' => const Color(0xFF9B2C26),
          _ => const Color(0xFF8A5A0B),
        },
      );
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill(this.status);

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'confirmed' => (const Color(0xFFDDF1E4), const Color(0xFF1F6B3A)),
      'rejected' => (const Color(0xFFF8DCDA), const Color(0xFF9B2C26)),
      _ => (const Color(0xFFFDEDCC), const Color(0xFF8A5A0B)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(tr(context, status), style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}
