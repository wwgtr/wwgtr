import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/user_font_service.dart';

Uint8List _validTtf({int padding = 8}) {
  final bytes = <int>[0x00, 0x01, 0x00, 0x00];
  bytes.addAll(List<int>.filled(padding, 0));
  return Uint8List.fromList(bytes);
}

Uint8List _validOtf() =>
    Uint8List.fromList([...('OTTO'.codeUnits), ...List<int>.filled(8, 0)]);

void main() {
  group('UserFontService.supportedExtensions', () {
    test('contains the common font formats only', () {
      expect(UserFontService.supportedExtensions, {'ttf', 'otf', 'ttc'});
      expect(UserFontService.supportedExtensions.contains('zip'), isFalse);
    });
  });

  group('UserFontService.fontsFromArchive', () {
    test('extracts valid fonts and skips other entries', () {
      final archive = Archive()
        ..addFile(ArchiveFile('fonts/Amiri-Regular.ttf', 0, _validTtf()))
        ..addFile(ArchiveFile('readme.txt', 0, Uint8List.fromList([1, 2, 3])))
        ..addFile(ArchiveFile('fonts/Droid.otf', 0, _validOtf()))
        ..addFile(
          ArchiveFile('fonts/broken.ttf', 0, Uint8List.fromList([9, 9, 9, 9])),
        );
      final zip = Uint8List.fromList(ZipEncoder().encode(archive));

      final fonts = UserFontService.fontsFromArchive(zip);

      expect(fonts.length, 2);
      expect(fonts.map((f) => f.name), [
        contains('Amiri-Regular.ttf'),
        contains('Droid.otf'),
      ]);
      expect(fonts.first.bytes.length, greaterThanOrEqualTo(4));
    });

    test('returns empty for a corrupt archive', () {
      final broken = Uint8List.fromList(List<int>.filled(64, 7));
      expect(UserFontService.fontsFromArchive(broken), isEmpty);
    });

    test('returns empty when the archive has no fonts', () {
      final archive = Archive()
        ..addFile(ArchiveFile('a.txt', 0, Uint8List.fromList([1, 2, 3])));
      final zip = Uint8List.fromList(ZipEncoder().encode(archive));
      expect(UserFontService.fontsFromArchive(zip), isEmpty);
    });
  });
}
