import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Active campaigns list (donor home) with category filter.
class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});
  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  String _category = 'all';

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    return Scaffold(
      appBar: HeaderBar(
        title: '${tr(context, 'hello')} ${user?.name ?? ''}',
        subtitle: tr(context, 'helpToday'),
        showBack: false,
        actions: const [SettingsMenu()],
      ),
      body: StreamBody<List<Campaign>>(
        stream: context.read<CampaignsRepository>().watchActive(),
        builder: (context, all) {
          final list = _category == 'all' ? all : all.where((c) => c.category == _category).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
            children: [
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final c in ['all', ...kCampaignCategories]) _chip(context, c),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                EmptyState(tr(context, all.isEmpty ? 'noCampaigns' : 'noCampaignsInCategory')),
              for (final c in list)
                Padding(padding: const EdgeInsets.only(bottom: 14), child: CampaignCard(campaign: c)),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(BuildContext context, String id) {
    final selected = _category == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: GestureDetector(
        onTap: () => setState(() => _category = id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? kGreen : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? kGreen : const Color(0xFFE6DDC4)),
          ),
          child: Text(tr(context, 'cat_$id'),
              style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : const Color(0xFF8A6A1E))),
        ),
      ),
    );
  }
}
