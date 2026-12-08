import 'dart:async';
import 'dart:ui' as ui;

import 'package:auditor_lib/src/core/platform/capture_vault.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A stored capture as an image the framework can show and cache.
///
/// The bytes are read and decrypted only when a widget that shows the capture
/// is laid out, and the decoded picture lives in the framework's image cache,
/// which is bounded. Nothing is read for captures that are off screen.
@immutable
class CaptureImage extends ImageProvider<CaptureImage> {
  const CaptureImage(this.vault, this.id);

  final CaptureVault vault;
  final String id;

  @override
  Future<CaptureImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<CaptureImage>(this);

  @override
  ImageStreamCompleter loadImage(
    CaptureImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: 1);

  Future<ui.Codec> _load(CaptureImage key, ImageDecoderCallback decode) async {
    try {
      final bytes = await key.vault.read(key.id);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return await decode(buffer);
    } on Object {
      // A failure is not kept: the next widget that asks tries again.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CaptureImage && identical(other.vault, vault) && other.id == id;

  @override
  int get hashCode => Object.hash(identityHashCode(vault), id);
}

/// What is shown in place of a capture that cannot be shown.
class CaptureProblemBox extends StatelessWidget {
  const CaptureProblemBox(this.error, {this.showText = true, super.key});

  final Object error;

  /// False in the small tiles of the grid, where only the icon fits.
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final problem = error is CaptureReadException
        ? (error as CaptureReadException).problem
        : CaptureReadProblem.damaged;
    final (icon, text) = switch (problem) {
      CaptureReadProblem.locked => (Icons.lock_outline, l10n.imageLocked),
      CaptureReadProblem.missing => (
        Icons.image_not_supported_outlined,
        l10n.imageMissing,
      ),
      CaptureReadProblem.damaged => (
        Icons.broken_image_outlined,
        l10n.imageDamaged,
      ),
    };
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Insets.s),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: scheme.outline, semanticLabel: text),
              if (showText) ...[
                const SizedBox(height: Insets.s),
                Text(text, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
