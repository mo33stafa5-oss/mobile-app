import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Opens the donation receipt (only meaningful for confirmed donations).
void showDonationReceipt(BuildContext context, Donation d) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReceiptSheet(donation: d),
  );
}

class _ReceiptSheet extends StatefulWidget {
  final Donation donation;
  const _ReceiptSheet({required this.donation});

  @override
  State<_ReceiptSheet> createState() => _ReceiptSheetState();
}

class _ReceiptSheetState extends State<_ReceiptSheet> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/quba_receipt_${widget.donation.id}.png');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.donation;
    final egp = tr(context, 'egp');
    final name = d.donorName.trim().isEmpty ? tr(context, 'dearDonor') : d.donorName.trim();
    final method = d.method == 'instapay' ? tr(context, 'instapay') : tr(context, 'vodafoneCash');
    final date = DateFormat('yyyy-MM-dd  HH:mm', 'en').format(d.createdAt);
    final no = d.id.length > 8 ? d.id.substring(0, 8).toUpperCase() : d.id.toUpperCase();

    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: const TextStyle(color: Colors.black54, fontSize: 13)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(v, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            ),
          ]),
        );

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: kCream, borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            RepaintBoundary(
              key: _key,
              child: Container(
                color: kCream,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kGold, width: 1.4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: const BoxDecoration(gradient: kTealGradient),
                      child: Column(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset('assets/icon/icon.png', width: 64, height: 64),
                        ),
                        const SizedBox(height: 8),
                        Text(tr(context, 'appName'),
                            style: const TextStyle(color: kGoldLight, fontSize: 22, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text(tr(context, 'receiptTitle'), style: const TextStyle(color: Colors.white, fontSize: 13)),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(children: [
                        const Icon(Icons.check_circle, color: Color(0xFF1F6B3A), size: 40),
                        const SizedBox(height: 8),
                        Text('${money(d.amount)} $egp',
                            style: const TextStyle(color: kGreen, fontSize: 32, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        Text('${tr(context, 'thankYou')} $name',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const Divider(height: 26, color: Color(0xFFEDE6D3)),
                        row(tr(context, 'receiptNo'), no),
                        row(tr(context, 'donorLabel'), name),
                        row(tr(context, 'campaignLabel'), d.campaignTitle.isEmpty ? '-' : d.campaignTitle),
                        row(tr(context, 'paymentMethod'), method),
                        row(tr(context, 'dateLabel'), date),
                        row(tr(context, 'statusLabel'), tr(context, 'confirmed')),
                        const Divider(height: 26, color: Color(0xFFEDE6D3)),
                        Text(tr(context, 'receiptFooter'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.black54, fontSize: 12, height: 1.5)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GoldButton(onPressed: _busy ? null : _share, child: _busy ? const BtnSpinner() : Text(tr(context, 'shareReceipt'))),
          ]),
        ),
      ),
    );
  }
}
