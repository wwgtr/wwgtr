import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Output formats supported by the export flow.
///
/// PNG keeps transparency, JPEG/WebP flatten nothing (WebP keeps alpha) and are
/// better suited for photos and message apps.
enum ExportImageFormat {
  png(label: 'PNG', mimeType: 'image/png', extension: 'png', quality: false),
  jpeg(label: 'JPEG', mimeType: 'image/jpeg', extension: 'jpg', quality: true),
  webp(label: 'WebP', mimeType: 'image/webp', extension: 'webp', quality: true),
  bmp(label: 'BMP', mimeType: 'image/bmp', extension: 'bmp', quality: false),
  tiff(
    label: 'TIFF',
    mimeType: 'image/tiff',
    extension: 'tiff',
    quality: false,
  );

  const ExportImageFormat({
    required this.label,
    required this.mimeType,
    required this.extension,
    required this.quality,
  });

  final String label;
  final String mimeType;
  final String extension;

  /// Whether the format honours the `quality` parameter when encoding.
  final bool quality;

  static ExportImageFormat fromIndex(int? index) {
    if (index == null ||
        index < 0 ||
        index >= ExportImageFormat.values.length) {
      return ExportImageFormat.png;
    }
    return ExportImageFormat.values[index];
  }
}

/// Captures a [RepaintBoundary] and saves/shares the resulting image.
class ImageExportService {
  const ImageExportService();

  /// Renders [boundaryKey] to an image and encodes it as [format].
  ///
  /// [pixelRatio] should come from `ShareCardSize.pixelRatio` so the output
  /// matches the exact target pixel size.
  Future<Uint8List?> capture(
    GlobalKey boundaryKey, {
    double pixelRatio = 3,
    ExportImageFormat format = ExportImageFormat.png,
    int quality = 92,
  }) async {
    final boundary =
        boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) return null;

    final pngBytes = byteData.buffer.asUint8List();
    return encode(pngBytes, format: format, quality: quality);
  }

  /// Re-encodes raw PNG [bytes] into [format]. PNG is returned untouched.
  ///
  /// Runs the actual decode/encode work on a background isolate via
  /// [compute]: at "ultra" resolution a story-sized card is several
  /// thousand pixels tall, and pure-Dart encoders (WebP especially) can take
  /// long enough to freeze the whole app -- not just this screen -- if run
  /// on the main isolate.
  Future<Uint8List> encode(
    Uint8List bytes, {
    ExportImageFormat format = ExportImageFormat.png,
    int quality = 92,
  }) {
    if (format == ExportImageFormat.png) return Future.value(bytes);
    return compute(_encodeImage, _EncodeRequest(bytes, format, quality));
  }

  /// Saves [bytes] to the device gallery. Returns `true` on success.
  Future<bool> saveToGallery(Uint8List bytes, {required String name}) async {
    try {
      if (!await Gal.hasAccess()) {
        await Gal.requestAccess();
      }
      await Gal.putImageBytes(bytes, name: name);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Shares [bytes] through the platform share sheet.
  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    required ExportImageFormat format,
    String? text,
  }) async {
    if (kIsWeb) {
      if (text != null && text.isNotEmpty) {
        await SharePlus.instance.share(ShareParams(text: text));
      }
      return;
    }

    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/$fileName';
    final file = XFile.fromData(
      bytes,
      name: fileName,
      path: path,
      mimeType: format.mimeType,
    );
    await file.saveTo(path);
    await SharePlus.instance.share(ShareParams(files: [file], text: text));
  }

  /// Shares a PDF document saved to a temporary file.
  Future<void> shareDocument(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    String? text,
  }) async {
    if (kIsWeb) return;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/$fileName';
    final file = XFile.fromData(
      bytes,
      name: fileName,
      path: path,
      mimeType: mimeType,
    );
    await file.saveTo(path);
    await SharePlus.instance.share(ShareParams(files: [file], text: text));
  }
}

/// Input for [_encodeImage], kept as plain, isolate-transferable data.
class _EncodeRequest {
  const _EncodeRequest(this.bytes, this.format, this.quality);

  final Uint8List bytes;
  final ExportImageFormat format;
  final int quality;
}

/// Runs on a background isolate via [compute]. Must be a top-level function.
Uint8List _encodeImage(_EncodeRequest request) {
  final bytes = request.bytes;
  final decoded = img.decodePng(bytes);
  if (decoded == null) return bytes;

  switch (request.format) {
    case ExportImageFormat.png:
      return bytes;
    case ExportImageFormat.jpeg:
      final canvas = img.Image(width: decoded.width, height: decoded.height);
      img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
      final flattened = img.compositeImage(canvas, decoded);
      return Uint8List.fromList(
        img.encodeJpg(flattened, quality: request.quality),
      );
    case ExportImageFormat.webp:
      return Uint8List.fromList(
        img.encodeWebP(decoded, lossless: false, quality: request.quality),
      );
    case ExportImageFormat.bmp:
      return Uint8List.fromList(img.encodeBmp(decoded));
    case ExportImageFormat.tiff:
      return Uint8List.fromList(img.encodeTiff(decoded));
  }
}
