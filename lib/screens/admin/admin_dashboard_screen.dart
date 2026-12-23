import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Admin home: numbers + per-campaign progress (raised / goal / remaining / spent).
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final egp = tr(context, 'egp');
    return Scaffold(
      appBar: HeaderBar(
        title: tr(context, 'adminPanel'),
        subtitle: '${tr(context, 'hello')} ${user?.name ?? ''}',
        showBack: false,
        actions: const [SettingsMenu()],
      ),
      body: StreamBody<List<Campaign>>(
        stream: context.read<CampaignsAdminRepository>().watchAll(),
        builder: (context, campaigns) => StreamBody<List<Donation>>(
          stream: context.read<DonationsAdminRepository>().watchPending(),
          builder: (context, pending) => StreamBody<List<Expense>>(
            stream: context.read<ExpensesRepository>().watch(),
            builder: (context, expenses) {
              final spentBy = <String, int>{};
              for (final e in expenses) {
                spentBy[e.campaignId] = (spentBy[e.campaignId] ?? 0) + e.amount;
              }
              final totalRaised = campaigns.fold<int>(0, (a, c) => a + c.raisedAmount);
              final totalSpent = expenses.fold<int>(0, (a, e) => a + e.amount);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  Row(children: [
                    Expanded(
                        child: _bigStat('${pending.length}', tr(context, 'pendingDonations'),
                            const LinearGradient(colors: [kTeal, kGreen]))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _bigStat('${campaigns.where((c) => c.isActive).length}', tr(context, 'activeCampaigns'),
                            const LinearGradient(colors: [kBlue, Color(0xFF123763)]))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: StatTile(value: money(totalRaised), label: '${tr(context, 'totalRaised')} ($egp)')),
                    const SizedBox(width: 10),
                    Expanded(child: StatTile(value: money(totalSpent), label: '${tr(context, 'totalSpent')} ($egp)')),
                  ]),
                  const SizedBox(height: 12),
                  _actionRow(context, Icons.check, tr(context, 'reviewDonations'), () => context.go(Routes.reviewDonations)),
                  _actionRow(context, Icons.add, tr(context, 'addCampaign'), () => context.push(Routes.editCampaign)),
                  _actionRow(context, Icons.description_outlined, tr(context, 'addExpense'), () => context.push(Routes.addExpense)),
                  const SizedBox(height: 10),
                  Text(tr(context, 'campaignsProgress'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  for (final c in campaigns)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(c.title, style: const TextStyle(fontWeight: FontWeight.w800))),
                              Text(tr(context, c.isActive ? 'active' : 'closed'),
                                  style: TextStyle(color: c.isActive ? kTeal : Colors.black45, fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 8),
                            ProgressBar(c.progress),
                            const SizedBox(height: 8),
                            Wrap(spacing: 16, runSpacing: 4, children: [
                              Text('${tr(context, 'raised')}: ${money(c.raisedAmount)}'),
                              Text('${tr(context, 'goal')}: ${money(c.goalAmount)}'),
                              Text('${tr(context, 'remaining')}: ${money(c.remaining)}'),
                              Text('${tr(context, 'spent')}: ${money(spentBy[c.id] ?? 0)}'),
                            ]),
                          ]),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _bigStat(String value, String label, Gradient g) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: g, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      );

  Widget _actionRow(BuildContext context, IconData icon, String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Card(
          child: ListTile(
            onTap: onTap,
            leading: IconCircle(icon),
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
            trailing: const Icon(Icons.chevron_left),
          ),
        ),
      );
}
