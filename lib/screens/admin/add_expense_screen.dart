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

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});
  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  String? _campaignId;
  File? _receipt;
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<ExpensesRepository>().add(
            campaignId: _campaignId!,
            title: _title.text.trim(),
            amount: int.parse(_amount.text.trim()),
            receipt: _receipt,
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
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'newExpense')),
      body: StreamBody<List<Campaign>>(
        stream: context.read<CampaignsAdminRepository>().watchAll(),
        builder: (context, campaigns) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _campaignId,
                decoration: InputDecoration(labelText: tr(context, 'campaign')),
                items: [for (final c in campaigns) DropdownMenuItem(value: c.id, child: Text(c.title))],
                onChanged: (v) => setState(() => _campaignId = v),
                validator: (v) => v == null ? tr(context, 'required') : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: tr(context, 'expenseDesc')),
                validator: (v) => (v ?? '').trim().isEmpty ? tr(context, 'required') : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: tr(context, 'amount')),
                validator: (v) => (int.tryParse((v ?? '').trim()) ?? 0) > 0 ? null : tr(context, 'invalidAmount'),
              ),
              const SizedBox(height: 12),
              ImagePickerTile(
                label: tr(context, 'invoiceImage'),
                file: _receipt,
                onPicked: (f) => setState(() => _receipt = f),
              ),
              const SizedBox(height: 20),
              GoldButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const BtnSpinner()
                    : Text(tr(context, 'saveExpense')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
