import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme.dart';

/// Faint 8-point star pattern used on headers and the splash.
class StarPatternPainter extends CustomPainter {
  final Color color;
  const StarPatternPainter({this.color = const Color(0x14FFFFFF)});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const cell = 46.0;
    const r = 15.0;
    for (double y = 0; y < size.height + cell; y += cell) {
      for (double x = 0; x < size.width + cell; x += cell) {
        final c = Offset(x, y);
        for (final rot in [0.0, math.pi / 4]) {
          final path = Path();
          for (var i = 0; i < 4; i++) {
            final a = rot + i * math.pi / 2 + math.pi / 4;
            final pt = c + Offset(math.cos(a), math.sin(a)) * r * 1.4;
            i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
          }
          path.close();
          canvas.drawPath(path, p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant StarPatternPainter old) => old.color != color;
}

/// Dark green header with star pattern and a curved bottom edge.
class HeaderBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool tall;
  final bool showBack;
  const HeaderBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.tall = false,
    this.showBack = true,
  });

  /// Height of the system status bar, so the header grows to fit under it.
  static double get _statusBar {
    final v = WidgetsBinding.instance.platformDispatcher.views.first;
    return v.padding.top / v.devicePixelRatio;
  }

  @override
  Size get preferredSize => Size.fromHeight((tall ? 130 : (subtitle != null ? 102 : 80)) + _statusBar);

  @override
  Widget build(BuildContext context) {
    final canPop = showBack && Navigator.of(context).canPop();
    return Container(
      height: preferredSize.height,
      decoration: const BoxDecoration(
        color: kGreen,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: StarPatternPainter())),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 16, 0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(title,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, fontSize: tall ? 24 : 19)),
                  ),
                  ...actions.map((a) => IconTheme(data: const IconThemeData(color: Colors.white), child: a)),
                  if (canPop)
                    Container(
                      margin: const EdgeInsetsDirectional.only(start: 6),
                      decoration: const BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
                      child: IconButton(
                        icon: const Icon(Icons.chevron_right, color: Colors.white),
                        onPressed: () => context.pop(),
                      ),
                    ),
                ]),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: const TextStyle(color: kGoldLight, fontSize: 13)),
                  ),
                const SizedBox(height: 22),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

/// Gold gradient primary button.
class GoldButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  const GoldButton({super.key, required this.onPressed, required this.child});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Container(
        decoration: BoxDecoration(
          gradient: kGoldGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x40CDA955), blurRadius: 14, offset: Offset(0, 6))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              child: DefaultTextStyle(
                style: const TextStyle(color: kGreen, fontWeight: FontWeight.w800, fontSize: 16),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small spinner sized for buttons.
class BtnSpinner extends StatelessWidget {
  const BtnSpinner({super.key});
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: kGreen));
}

/// Round beige icon badge.
class IconCircle extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final Color? bg;
  const IconCircle(this.icon, {super.key, this.color, this.bg});
  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: bg ?? kBeige, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: color ?? const Color(0xFF8A6A1E)),
      );
}

class NavItem {
  final String path;
  final IconData icon;
  final String label;
  const NavItem(this.path, this.icon, this.label);
}

/// Floating dark green bottom bar.
class FloatingNavBar extends StatelessWidget {
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  const FloatingNavBar({super.key, required this.items, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: kGreenDeep, borderRadius: BorderRadius.circular(26)),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == index ? const Color(0xFF1B4F45) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(items[i].icon, size: 22, color: i == index ? kGoldLight : Colors.white70),
                    const SizedBox(height: 2),
                    Text(items[i].label,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == index ? FontWeight.w800 : FontWeight.w500,
                            color: i == index ? kGoldLight : Colors.white70)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Dashed rounded border box (receipt / image upload).
class DashedBox extends StatelessWidget {
  final Widget child;
  final double height;
  const DashedBox({super.key, required this.child, this.height = 96});
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedPainter(),
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(color: const Color(0xFFFFFBEF), borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.center,
          child: child,
        ),
      );
}

class _DashedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    final paint = Paint()
      ..color = kGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
