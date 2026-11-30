import 'dart:typed_data';

import 'package:bokrah_retailer/app/features/settings/data/services/icon_image_processor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _makePng(int width, int height) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  img.fill(image, color: img.ColorRgba8(30, 120, 220, 255));
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List _makeJpg(int width, int height) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(200, 60, 40));
  return Uint8List.fromList(img.encodeJpg(image));
}

List<int> _readIcoFrameWidths(Uint8List icoBytes) {
  final data = ByteData.sublistView(icoBytes);
  final count = data.getUint16(4, Endian.little);
  final widths = <int>[];
  for (var i = 0; i < count; i++) {
    final rawWidth = data.getUint8(6 + i * 16);
    widths.add(rawWidth == 0 ? 256 : rawWidth);
  }
  return widths;
}

void main() {
  late IconImageProcessor processor;

  setUp(() {
    processor = const IconImageProcessor();
  });

  group('IconImageProcessor', () {
    test('rejects unsupported file extensions', () {
      expect(
        () => processor.processBytes(
          bytes: _makePng(32, 32),
          fileName: 'logo.gif',
        ),
        throwsA(
          isA<IconValidationException>().having(
            (e) => e.code,
            'code',
            IconValidationErrorCode.unsupportedFormat,
          ),
        ),
      );
    });

    test('rejects files larger than 10 MB', () {
      final oversized = Uint8List(IconImageProcessor.maxFileSizeBytes + 1);
      expect(
        () => processor.processBytes(bytes: oversized, fileName: 'huge.png'),
        throwsA(
          isA<IconValidationException>().having(
            (e) => e.code,
            'code',
            IconValidationErrorCode.fileTooLarge,
          ),
        ),
      );
    });

    test('rejects corrupt image bytes', () {
      expect(
        () => processor.processBytes(
          bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
          fileName: 'broken.png',
        ),
        throwsA(
          isA<IconValidationException>().having(
            (e) => e.code,
            'code',
            IconValidationErrorCode.invalidImageData,
          ),
        ),
      );
    });

    test(
      'pads non-square PNG onto transparent square and encodes multi-size ICO (16, 32, 48, 256)',
      () {
        final widePng = _makePng(200, 100);
        final result = processor.processBytes(
          bytes: widePng,
          fileName: 'brand.PNG',
        );

        expect(result.isPassthroughIco, isFalse);
        expect(_readIcoFrameWidths(result.icoBytes), [16, 32, 48, 256]);

        final preview = img.decodePng(result.previewPngBytes);
        expect(preview, isNotNull);
        expect(preview!.width, 256);
        expect(preview.height, 256);
        // Top-left corner should be transparent padding because source was 2:1 wide.
        expect(preview.getPixel(0, 0).a, 0);
        // Center pixel should be opaque blue from the source image.
        expect(preview.getPixel(128, 128).a, 255);
      },
    );

    test('converts JPEG into valid multi-size ICO', () {
      final jpg = _makeJpg(128, 128);
      final result = processor.processBytes(bytes: jpg, fileName: 'store.jpeg');

      expect(result.isPassthroughIco, isFalse);
      expect(_readIcoFrameWidths(result.icoBytes), [16, 32, 48, 256]);
    });

    test('validates and passes through valid ICO bytes untouched', () {
      final generated = processor.processBytes(
        bytes: _makePng(64, 64),
        fileName: 'seed.png',
      );

      final passthrough = processor.processBytes(
        bytes: generated.icoBytes,
        fileName: 'custom.ico',
      );

      expect(passthrough.isPassthroughIco, isTrue);
      expect(passthrough.icoBytes, equals(generated.icoBytes));
      expect(img.decodePng(passthrough.previewPngBytes), isNotNull);
    });
  });
}
