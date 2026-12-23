import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/routes.dart';
import '../../models/models.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Admin: list of all campaigns with edit and delete.
class AdminCampaignsScreen extends StatelessWidget {
  const AdminCampaignsScreen({super.key});

  Future<void> _delete(BuildContext context, Campaign c) async {
    final repo = context.read<CampaignsAdminRepository>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.title),
        content: Text(tr(ctx, 'deleteCampaignQ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(ctx, 'cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(ctx, 'delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await repo.delete(c.id);
    } catch (_) {
      if (context.mounted) showMsg(context, tr(context, 'error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'manageCampaigns'), actions: const [SettingsMenu()]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.editCampaign),
        icon: const Icon(Icons.add),
        label: Text(tr(context, 'addCampaign')),
      ),
      body: StreamBody<List<Campaign>>(
        stream: context.read<CampaignsAdminRepository>().watchAll(),
        builder: (context, list) {
          if (list.isEmpty) return EmptyState(tr(context, 'noCampaigns'));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              for (final c in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CampaignCard(
                    campaign: c,
                    onTap: () => context.push(Routes.editCampaign, extra: c),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _delete(context, c),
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
