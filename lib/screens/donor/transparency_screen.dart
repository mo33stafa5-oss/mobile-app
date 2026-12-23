import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// Where the money went: confirmed totals, spending, and every expense with its receipt.
class TransparencyScreen extends StatelessWidget {
  const TransparencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'transparency'), showBack: false, actions: const [SettingsMenu()]),
      body: StreamBody<Totals>(
        stream: context.read<TransparencyRepository>().totals(),
        builder: (context, totals) {
          final egp = tr(context, 'egp');
          return StreamBody<List<Campaign>>(
            stream: context.read<CampaignsRepository>().watchAll(),
            builder: (context, campaigns) {
              final names = {for (final c in campaigns) c.id: c.title};
              return StreamBody<List<Expense>>(
                stream: context.read<ExpensesRepository>().watch(),
                builder: (context, expenses) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(children: [
                            SizedBox(
                              width: 86,
                              height: 86,
                              child: CustomPaint(painter: _DonutPainter(totals.spentRatio)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${(totals.spentRatio * 100).round()}%',
                                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF8A6A1E))),
                                Text(tr(context, 'spentPercent'), style: const TextStyle(color: Colors.black54, fontSize: 12)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: StatTile(value: money(totals.raised), label: '${tr(context, 'totalRaised')} ($egp)')),
                        const SizedBox(width: 10),
                        Expanded(child: StatTile(value: money(totals.spent), label: '${tr(context, 'totalSpent')} ($egp)')),
                      ]),
                      const SizedBox(height: 6),
                      StatTile(value: money(totals.remaining), label: '${tr(context, 'remaining')} ($egp)'),
                      const SizedBox(height: 16),
                      Text(tr(context, 'expenses'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 8),
                      if (expenses.isEmpty) EmptyState(tr(context, 'noExpenses')),
                      for (final e in expenses)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(children: [
                                const IconCircle(Icons.description_outlined),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(e.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                                    Text('${money(e.amount)} $egp ${names[e.campaignId] != null ? '· ${names[e.campaignId]}' : ''}',
                                        style: const TextStyle(color: Colors.black54, fontSize: 12)),
                                  ]),
                                ),
                                if (e.receiptUrl.isNotEmpty)
                                  GestureDetector(
                                    onTap: () => showReceipt(context, e.receiptUrl),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: const Color(0xFFDDEFEA), borderRadius: BorderRadius.circular(20)),
                                      child: Text(tr(context, 'receipt'),
                                          style: const TextStyle(color: kTeal, fontWeight: FontWeight.w800, fontSize: 12)),
                                    ),
                                  ),
                              ]),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double ratio;
  _DonutPainter(this.ratio);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.17;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = kBeige);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * ratio, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = kGold);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.ratio != ratio;
}
