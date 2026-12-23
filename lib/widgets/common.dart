import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/l10n.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import 'design.dart';

String money(int v) => NumberFormat.decimalPattern('en').format(v);

/// Picks a photo and shrinks it so it fits inside a Firestore document (~100-250 KB).
Future<File?> pickImage() async {
  final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 900, imageQuality: 55);
  return x == null ? null : File(x.path);
}

final Map<String, Uint8List> _imageCache = {};

/// Shows an image from a data URL (stored in Firestore) or a normal http(s) URL.
class AppImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext)? fallback;
  const AppImage(this.src, {super.key, this.fit = BoxFit.cover, this.width, this.height, this.fallback});

  @override
  Widget build(BuildContext context) {
    Widget fb() => fallback?.call(context) ?? const Icon(Icons.broken_image, size: 48);
    if (src.startsWith('data:')) {
      try {
        final bytes = _imageCache.putIfAbsent(src, () => base64Decode(src.substring(src.indexOf(',') + 1)));
        return Image.memory(bytes,
            fit: fit, width: width, height: height, gaplessPlayback: true, errorBuilder: (_, __, ___) => fb());
      } catch (_) {
        return fb();
      }
    }
    return Image.network(src, fit: fit, width: width, height: height, errorBuilder: (_, __, ___) => fb());
  }
}

void showMsg(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Language toggle + sign out.
class SettingsMenu extends StatelessWidget {
  const SettingsMenu({super.key});

  @override
  Widget build(BuildContext context) {
    // Labels are resolved here (during build): tr() uses context.watch, which
    // cannot be called later from inside itemBuilder (that stopped the menu opening).
    final langLabel = tr(context, 'language');
    final logoutLabel = tr(context, 'logout');
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (v) {
        if (v == 'lang') context.read<LocaleController>().toggle();
        if (v == 'logout') context.read<AuthService>().signOut();
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'lang', child: Row(children: [const Icon(Icons.language, size: 20, color: kGreen), const SizedBox(width: 10), Text(langLabel)])),
        PopupMenuItem(value: 'logout', child: Row(children: [const Icon(Icons.logout, size: 20, color: kGreen), const SizedBox(width: 10), Text(logoutLabel)])),
      ],
    );
  }
}

class ProgressBar extends StatelessWidget {
  final double value;
  const ProgressBar(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 8,
      decoration: BoxDecoration(color: kBeige, borderRadius: BorderRadius.circular(8)),
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(decoration: BoxDecoration(gradient: kProgressGradient, borderRadius: BorderRadius.circular(8))),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final Color? color;
  const StatTile({super.key, required this.value, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800, color: color ?? kInk)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class CampaignImage extends StatelessWidget {
  final String url;
  final double height;
  const CampaignImage(this.url, {super.key, this.height = 140});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(gradient: kTealGradient),
      child: const Icon(Icons.volunteer_activism, size: 52, color: kGoldLight),
    );
    if (url.isEmpty) return placeholder;
    return AppImage(url, height: height, width: double.infinity, fallback: (_) => placeholder);
  }
}

/// Campaign card with progress. [onTap] defaults to opening the details page.
class CampaignCard extends StatelessWidget {
  final Campaign campaign;
  final VoidCallback? onTap;
  final Widget? trailing;
  const CampaignCard({super.key, required this.campaign, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    final egp = tr(context, 'egp');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => context.push('${Routes.campaign}/${c.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CampaignImage(c.imageUrl),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(c.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                    if (trailing != null) trailing!,
                  ]),
                  const SizedBox(height: 10),
                  ProgressBar(c.progress),
                  const SizedBox(height: 8),
                  Text(
                    '${(c.progress * 100).round()}% — ${money(c.raisedAmount)} / ${money(c.goalAmount)} $egp',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Builds a screen from a stream with loading / error handling.
class StreamBody<T> extends StatelessWidget {
  final Stream<T> stream;
  final Widget Function(BuildContext, T) builder;
  const StreamBody({super.key, required this.stream, required this.builder});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text(tr(context, 'error')));
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        return builder(context, snap.data as T);
      },
    );
  }
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
        ),
      );
}

/// Image picker button used for receipts / campaign images.
class ImagePickerTile extends StatelessWidget {
  final String label;
  final File? file;
  final String? existingUrl;
  final ValueChanged<File> onPicked;
  const ImagePickerTile({super.key, required this.label, required this.file, required this.onPicked, this.existingUrl});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final f = await pickImage();
        if (f != null) onPicked(f);
      },
      child: DashedBox(
        height: 104,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: file != null
              ? Image.file(file!, fit: BoxFit.cover, width: double.infinity, height: 104)
              : (existingUrl != null && existingUrl!.isNotEmpty)
                  ? AppImage(existingUrl!, width: double.infinity, height: 104)
                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.upload_outlined, size: 26, color: Color(0xFF8A6A1E)),
                      const SizedBox(height: 6),
                      Text(label, style: const TextStyle(color: Color(0xFF8A6A1E))),
                    ]),
        ),
      ),
    );
  }
}

void showReceipt(BuildContext context, String url) {
  showDialog(
    context: context,
    builder: (_) => Dialog(
      child: InteractiveViewer(child: AppImage(url, fit: BoxFit.contain)),
    ),
  );
}
