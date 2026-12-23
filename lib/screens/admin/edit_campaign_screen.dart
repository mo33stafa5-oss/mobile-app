import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../models/models.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Add a campaign, or edit one when [campaign] is given.
class EditCampaignScreen extends StatefulWidget {
  final Campaign? campaign;
  const EditCampaignScreen({super.key, this.campaign});
  @override
  State<EditCampaignScreen> createState() => _EditCampaignScreenState();
}

class _EditCampaignScreenState extends State<EditCampaignScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.campaign?.title);
  late final _story = TextEditingController(text: widget.campaign?.story);
  late final _goal = TextEditingController(text: widget.campaign?.goalAmount.toString());
  late bool _active = widget.campaign?.isActive ?? true;
  late String _category = kCampaignCategories.contains(widget.campaign?.category) ? widget.campaign!.category : 'other';
  File? _image;
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    _story.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<CampaignsAdminRepository>().save(
            id: widget.campaign?.id,
            title: _title.text.trim(),
            story: _story.text.trim(),
            goalAmount: int.parse(_goal.text.trim()),
            active: _active,
            category: _category,
            image: _image,
          );
      if (!mounted) return;
      showMsg(context, tr(context, 'saved'));
      context.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, tr(context, 'error'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String? req(String? v) => (v ?? '').trim().isEmpty ? tr(context, 'required') : null;
    return Scaffold(
      appBar: HeaderBar(title: tr(context, widget.campaign == null ? 'newCampaign' : 'editCampaign')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _title, decoration: InputDecoration(labelText: tr(context, 'title')), validator: req),
            const SizedBox(height: 12),
            TextFormField(
              controller: _story,
              maxLines: 6,
              decoration: InputDecoration(labelText: tr(context, 'story')),
              validator: req,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _goal,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: tr(context, 'goalEgp')),
              validator: (v) => (int.tryParse((v ?? '').trim()) ?? 0) > 0 ? null : tr(context, 'invalidAmount'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: InputDecoration(labelText: tr(context, 'category')),
              items: [
                for (final c in kCampaignCategories) DropdownMenuItem(value: c, child: Text(tr(context, 'cat_$c'))),
              ],
              onChanged: (v) => setState(() => _category = v ?? 'other'),
            ),
            const SizedBox(height: 12),
            ImagePickerTile(
              label: tr(context, 'campaignImage'),
              file: _image,
              existingUrl: widget.campaign?.imageUrl,
              onPicked: (f) => setState(() => _image = f),
            ),
            SwitchListTile(
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              title: Text(tr(context, 'campaignActive')),
            ),
            const SizedBox(height: 8),
            GoldButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const BtnSpinner()
                  : Text(tr(context, 'save')),
            ),
          ],
        ),
      ),
    );
  }
}
