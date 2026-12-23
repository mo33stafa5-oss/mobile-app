import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Payment page: amount + method (Vodafone Cash / InstaPay) + receipt photo.
class DonateScreen extends StatefulWidget {
  final String campaignId;
  const DonateScreen({super.key, required this.campaignId});
  @override
  State<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends State<DonateScreen> {
  final _amount = TextEditingController();
  String _method = 'vodafone';
  File? _receipt;
  bool _loading = false;

  static const _quick = [100, 250, 500, 1000];

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit(Campaign c) async {
    final amount = int.tryParse(_amount.text.trim()) ?? 0;
    if (amount <= 0) {
      showMsg(context, tr(context, 'invalidAmount'));
      return;
    }
    if (_receipt == null) {
      showMsg(context, tr(context, 'receiptRequired'));
      return;
    }
    final user = context.read<AuthService>().currentUser!;
    setState(() => _loading = true);
    try {
      await context.read<DonationsRepository>().create(
            campaign: c,
            donorId: user.uid,
            donorName: user.name,
            amount: amount,
            method: _method,
            receipt: _receipt!,
          );
      if (!mounted) return;
      showMsg(context, tr(context, 'donationSent'));
      context.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, tr(context, 'error'));
      }
    }
  }

  Widget _methodTile(String id, String label, IconData icon, String target) {
    final selected = _method == id;
    return GestureDetector(
      onTap: () => setState(() => _method = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? kGold : const Color(0xFFEDE6D3), width: selected ? 1.6 : 1),
        ),
        child: Row(children: [
          IconCircle(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              if (selected)
                Text(target, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.black54, fontSize: 13)),
            ]),
          ),
          if (selected) ...[
            IconButton(
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () => Clipboard.setData(ClipboardData(text: target)),
            ),
            const Icon(Icons.check, color: kTeal),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = int.tryParse(_amount.text.trim());
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'donate')),
      body: StreamBody<Campaign?>(
        stream: context.read<CampaignsRepository>().watchOne(widget.campaignId),
        builder: (context, c) {
          if (c == null) return EmptyState(tr(context, 'error'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(c.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                for (final q in _quick)
                  GestureDetector(
                    onTap: () => setState(() => _amount.text = '$q'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: amount == q ? kGreen : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: amount == q ? kGreen : const Color(0xFFE6DDC4)),
                      ),
                      child: Text('$q',
                          style: TextStyle(fontWeight: FontWeight.w800, color: amount == q ? Colors.white : const Color(0xFF8A6A1E))),
                    ),
                  ),
              ]),
              const SizedBox(height: 12),
              Text(tr(context, 'amount'), style: const TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 16),
              Text(tr(context, 'paymentMethod'), style: const TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 6),
              _methodTile('vodafone', tr(context, 'vodafoneCash'), Icons.smartphone, PaymentConfig.vodafoneCashNumber),
              _methodTile('instapay', tr(context, 'instapay'), Icons.currency_exchange, PaymentConfig.instaPayAddress),
              const SizedBox(height: 4),
              ImagePickerTile(
                label: tr(context, 'uploadReceipt'),
                file: _receipt,
                onPicked: (f) => setState(() => _receipt = f),
              ),
              const SizedBox(height: 18),
              GoldButton(
                onPressed: _loading ? null : () => _submit(c),
                child: _loading ? const BtnSpinner() : Text(tr(context, 'submitDonation')),
              ),
            ],
          );
        },
      ),
    );
  }
}
