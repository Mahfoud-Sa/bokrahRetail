import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

enum IconValidationErrorCode {
  unsupportedFormat,
  fileTooLarge,
  invalidImageData,
}

class IconValidationException implements Exception {
  final IconValidationErrorCode code;
  final String message;

  const IconValidationException(this.code, this.message);

  @override
  String toString() => 'IconValidationException($code): $message';
}

class ProcessedIconResult {
  final Uint8List icoBytes;
  final Uint8List previewPngBytes;
  final bool isPassthroughIco;

  const ProcessedIconResult({
    required this.icoBytes,
    required this.previewPngBytes,
    required this.isPassthroughIco,
  });
}

class IconImageProcessor {
  static const int maxFileSizeBytes = 10 * 1024 * 1024;
  static const Set<String> supportedExtensions = {'png', 'jpg', 'jpeg', 'ico'};
  static const List<int> icoSizes = [16, 32, 48, 256];

  const IconImageProcessor();

  ProcessedIconResult processBytes({
    required Uint8List bytes,
    required String fileName,
  }) {
    final ext = p.extension(fileName).replaceFirst('.', '').toLowerCase();
    if (!supportedExtensions.contains(ext)) {
      throw IconValidationException(
        IconValidationErrorCode.unsupportedFormat,
        'Unsupported icon format: .$ext',
      );
    }

    if (bytes.isEmpty) {
      throw const IconValidationException(
        IconValidationErrorCode.invalidImageData,
        'Image file is empty.',
      );
    }

    if (bytes.length > maxFileSizeBytes) {
      throw const IconValidationException(
        IconValidationErrorCode.fileTooLarge,
        'Image file exceeds the 10 MB size limit.',
      );
    }

    if (ext == 'ico') {
      return _processIco(bytes);
    }

    return _processRaster(bytes);
  }

  ProcessedIconResult _processRaster(Uint8List bytes) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
      throw const IconValidationException(
        IconValidationErrorCode.invalidImageData,
        'Could not decode raster image.',
      );
    }

    final squareCanvas = _padToTransparentSquare(decoded);
    final frames = <int, Uint8List>{};
    for (final size in icoSizes) {
      final resized = img.copyResize(
        squareCanvas,
        width: size,
        height: size,
        interpolation: img.Interpolation.average,
      );
      frames[size] = Uint8List.fromList(img.encodePng(resized));
    }

    final icoBytes = _encodePngIco(frames);
    final previewPng = frames[256]!;

    return ProcessedIconResult(
      icoBytes: icoBytes,
      previewPngBytes: previewPng,
      isPassthroughIco: false,
    );
  }

  ProcessedIconResult _processIco(Uint8List bytes) {
    final entries = _validateAndReadIcoEntries(bytes);
    final previewPng = _extractPreviewPngFromIco(bytes, entries);

    return ProcessedIconResult(
      icoBytes: Uint8List.fromList(bytes),
      previewPngBytes: previewPng,
      isPassthroughIco: true,
    );
  }

  img.Image _padToTransparentSquare(img.Image source) {
    final side = math.max(source.width, source.height);
    final canvas = img.Image(width: side, height: side, numChannels: 4);
    img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));

    final dstX = (side - source.width) ~/ 2;
    final dstY = (side - source.height) ~/ 2;
    img.compositeImage(canvas, source, dstX: dstX, dstY: dstY);
    return canvas;
  }

  Uint8List _encodePngIco(Map<int, Uint8List> framesBySize) {
    final sizes = icoSizes;
    final headerAndDirSize = 6 + sizes.length * 16;
    var totalSize = headerAndDirSize;
    for (final size in sizes) {
      totalSize += framesBySize[size]!.length;
    }

    final output = Uint8List(totalSize);
    final view = ByteData.sublistView(output);

    // ICONDIR header
    view.setUint16(0, 0, Endian.little); // reserved
    view.setUint16(2, 1, Endian.little); // type = 1 (ICO)
    view.setUint16(4, sizes.length, Endian.little); // count

    var dataOffset = headerAndDirSize;
    for (var i = 0; i < sizes.length; i++) {
      final size = sizes[i];
      final png = framesBySize[size]!;
      final entryOffset = 6 + i * 16;
      final dimByte = size >= 256 ? 0 : size;

      view.setUint8(entryOffset + 0, dimByte); // width
      view.setUint8(entryOffset + 1, dimByte); // height
      view.setUint8(entryOffset + 2, 0); // color count
      view.setUint8(entryOffset + 3, 0); // reserved
      view.setUint16(entryOffset + 4, 1, Endian.little); // planes
      view.setUint16(entryOffset + 6, 32, Endian.little); // bit count
      view.setUint32(entryOffset + 8, png.length, Endian.little); // bytesInRes
      view.setUint32(entryOffset + 12, dataOffset, Endian.little); // offset

      output.setRange(dataOffset, dataOffset + png.length, png);
      dataOffset += png.length;
    }

    return output;
  }

  List<_IcoEntry> _validateAndReadIcoEntries(Uint8List bytes) {
    if (bytes.length < 6) {
      throw const IconValidationException(
        IconValidationErrorCode.invalidImageData,
        'ICO file is too small.',
      );
    }

    final view = ByteData.sublistView(bytes);
    final reserved = view.getUint16(0, Endian.little);
    final type = view.getUint16(2, Endian.little);
    final count = view.getUint16(4, Endian.little);

    if (reserved != 0 || type != 1 || count == 0) {
      throw const IconValidationException(
        IconValidationErrorCode.invalidImageData,
        'Invalid ICO header.',
      );
    }

    final dirEnd = 6 + count * 16;
    if (bytes.length < dirEnd) {
      throw const IconValidationException(
        IconValidationErrorCode.invalidImageData,
        'ICO directory truncated.',
      );
    }

    final entries = <_IcoEntry>[];
    for (var i = 0; i < count; i++) {
      final offset = 6 + i * 16;
      final rawW = view.getUint8(offset);
      final rawH = view.getUint8(offset + 1);
      final bytesInRes = view.getUint32(offset + 8, Endian.little);
      final imageOffset = view.getUint32(offset + 12, Endian.little);

      if (bytesInRes == 0 || imageOffset + bytesInRes > bytes.length) {
        throw const IconValidationException(
          IconValidationErrorCode.invalidImageData,
          'ICO frame data out of bounds.',
        );
      }

      entries.add(
        _IcoEntry(
          width: rawW == 0 ? 256 : rawW,
          height: rawH == 0 ? 256 : rawH,
          bytesInRes: bytesInRes,
          imageOffset: imageOffset,
        ),
      );
    }

    return entries;
  }

  Uint8List _extractPreviewPngFromIco(
    Uint8List bytes,
    List<_IcoEntry> entries,
  ) {
    // Prefer the largest PNG-encoded frame directly if present.
    final sorted = [...entries]..sort((a, b) => b.width.compareTo(a.width));
    for (final entry in sorted) {
      final slice = bytes.sublist(
        entry.imageOffset,
        entry.imageOffset + entry.bytesInRes,
      );
      if (slice.length >= 8 &&
          slice[0] == 0x89 &&
          slice[1] == 0x50 &&
          slice[2] == 0x4E &&
          slice[3] == 0x47) {
        final decoded = img.decodePng(slice);
        if (decoded != null) {
          final square = _padToTransparentSquare(decoded);
          final resized = img.copyResize(
            square,
            width: 256,
            height: 256,
            interpolation: img.Interpolation.average,
          );
          return Uint8List.fromList(img.encodePng(resized));
        }
      }
    }

    final decodedIco = img.decodeIco(bytes);
    if (decodedIco == null) {
      throw const IconValidationException(
        IconValidationErrorCode.invalidImageData,
        'Could not decode ICO preview image.',
      );
    }
    final square = _padToTransparentSquare(decodedIco);
    final resized = img.copyResize(
      square,
      width: 256,
      height: 256,
      interpolation: img.Interpolation.average,
    );
    return Uint8List.fromList(img.encodePng(resized));
  }
}

class _IcoEntry {
  final int width;
  final int height;
  final int bytesInRes;
  final int imageOffset;

  const _IcoEntry({
    required this.width,
    required this.height,
    required this.bytesInRes,
    required this.imageOffset,
  });
}
