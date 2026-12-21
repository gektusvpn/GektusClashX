import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gektusclashx/common/service_logo_cache.dart';

/// Displays a provider logo from the shared memory/disk cache.
///
/// Keeping this in one widget prevents the app icon from flashing while a
/// cached provider logo is restored on startup.
class ServiceLogoImage extends StatefulWidget {
  const ServiceLogoImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.fallback,
    this.cache,
  });

  final String? url;
  final BoxFit fit;
  final Widget? fallback;
  final ServiceLogoCache? cache;

  @override
  State<ServiceLogoImage> createState() => _ServiceLogoImageState();
}

class _ServiceLogoImageState extends State<ServiceLogoImage> {
  Future<Uint8List?>? _loadFuture;
  Uint8List? _initialBytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ServiceLogoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.cache != widget.cache) _load();
  }

  void _load() {
    final url = widget.url;
    final cache = widget.cache ?? serviceLogoCache;
    _initialBytes = url == null ? null : cache.get(url);
    _loadFuture = url == null ? null : cache.load(url);
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.fallback ??
        Image.asset(
          'assets/images/icon.png',
          fit: widget.fit,
        );
    final url = widget.url;
    if (url == null || url.isEmpty) return fallback;

    return FutureBuilder<Uint8List?>(
      future: _loadFuture,
      initialData: _initialBytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data ?? _initialBytes;
        if (bytes == null) {
          return snapshot.connectionState == ConnectionState.done
              ? fallback
              : const SizedBox.expand();
        }
        final isSvg =
            Uri.tryParse(url)?.path.toLowerCase().endsWith('.svg') ?? false;
        if (isSvg) {
          return SvgPicture.memory(
            bytes,
            fit: widget.fit,
            errorBuilder: (_, __, ___) => fallback,
          );
        }
        return Image(
          image: MediaQuery.disableAnimationsOf(context)
              ? _FirstFrameImage(bytes)
              : MemoryImage(bytes),
          fit: widget.fit,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => fallback,
        );
      },
    );
  }
}

// MemoryImage includes the runtime type in its cache key, so a running
// animation can never supply a later frame to a reduced-motion listener.
class _FirstFrameImage extends MemoryImage {
  const _FirstFrameImage(super.bytes);

  @override
  ImageStreamCompleter loadImage(
          MemoryImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_firstFrame(decode));

  Future<ImageInfo> _firstFrame(ImageDecoderCallback decode) async {
    final codec = await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    try {
      final frame = await codec.getNextFrame();
      return ImageInfo(image: frame.image, scale: scale);
    } finally {
      codec.dispose();
    }
  }
}
