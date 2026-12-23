import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/routes.dart';
import '../../models/models.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

class CampaignDetailsScreen extends StatelessWidget {
  final String campaignId;
  const CampaignDetailsScreen({super.key, required this.campaignId});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<CampaignsRepository>();
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'campaignDetails')),
      body: StreamBody<Campaign?>(
        stream: repo.watchOne(campaignId),
        builder: (context, c) {
          if (c == null) return EmptyState(tr(context, 'error'));
          final egp = tr(context, 'egp');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    CampaignImage(c.imageUrl, height: 200),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text(c.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold))),
                            Chip(label: Text(tr(context, c.isActive ? 'active' : 'closed'))),
                          ]),
                          const SizedBox(height: 12),
                          ProgressBar(c.progress),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(child: StatTile(value: money(c.raisedAmount), label: tr(context, 'raised'))),
                            Expanded(child: StatTile(value: money(c.goalAmount), label: tr(context, 'goal'))),
                            Expanded(child: StatTile(value: money(c.remaining), label: tr(context, 'remaining'))),
                          ]),
                          Center(child: Text(egp, style: Theme.of(context).textTheme.bodySmall)),
                          const SizedBox(height: 16),
                          Text(c.story, style: Theme.of(context).textTheme.bodyLarge),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () => context.go(Routes.transparency),
                            icon: const Icon(Icons.verified_outlined),
                            label: Text(tr(context, 'transparency')),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (c.isActive)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: GoldButton(
                      onPressed: () => context.push('${Routes.donate}/${c.id}'),
                      child: Text(tr(context, 'donateNow')),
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
