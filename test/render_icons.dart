// Run explicitly with "flutter test test/render_icons.dart" after changing Logo.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:certy/design.dart' show Logo;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Export Certy launcher icons', () async {
    await _export('web/favicon.png', 16, scale: .92);
    for (final size in [192, 512]) {
      await _export('web/icons/Icon-$size.png', size);
      await _export('web/icons/Icon-maskable-$size.png', size, scale: .62);
    }
    const densities = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in densities.entries) {
      await _export(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final icons = jsonDecode(await File('$ios/Contents.json').readAsString());
    final sizes = <String, int>{};
    for (final icon in icons['images']) {
      final points = double.parse(icon['size'].split('x').first);
      final scale = int.parse(icon['scale'].split('x').first);
      sizes[icon['filename']] = (points * scale).round();
    }
    for (final entry in sizes.entries) {
      await _export('$ios/${entry.key}', entry.value);
    }
  });
}

Future<void> _export(String path, int size, {double scale = .75}) async {
  final recorder = ui.PictureRecorder();
  final margin = size * (1 - scale) / 2;
  final canvas = ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xffffffff), ui.BlendMode.src)
    ..translate(margin, margin);
  const Logo().paint(canvas, ui.Size.square(size * scale));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  picture.dispose();
  final rgba = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  final png = _opaquePng(rgba, size);
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  expect(frame.image.width, size);
  expect(frame.image.height, size);
  frame.image.dispose();
  codec.dispose();
  await File(path).writeAsBytes(png);
}

// The App Store icon must have no alpha channel. Encode truecolor RGB with
// unfiltered rows so this generation tool needs no additional dependencies.
Uint8List _opaquePng(Uint8List rgba, int size) {
  final rgb = Uint8List(size * (size * 3 + 1));
  var j = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    if (i % (size * 4) == 0) j++; // PNG filter byte 0
    if (rgba[i + 3] != 255) throw StateError('Unexpected transparency');
    rgb[j++] = rgba[i];
    rgb[j++] = rgba[i + 1];
    rgb[j++] = rgba[i + 2];
  }
  final output = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  Uint8List word(int n) => (ByteData(4)..setUint32(0, n)).buffer.asUint8List();
  void chunk(String name, List<int> body) {
    final bytes = [...ascii.encode(name), ...body];
    var crc = 0xffffffff;
    for (final byte in bytes) {
      crc ^= byte;
      for (var i = 0; i < 8; i++) {
        crc = (crc >> 1) ^ (crc.isOdd ? 0xedb88320 : 0);
      }
    }
    output
      ..add(word(body.length))
      ..add(bytes)
      ..add(word(crc ^ 0xffffffff));
  }

  chunk('IHDR', [...word(size), ...word(size), 8, 2, 0, 0, 0]);
  chunk('IDAT', zlib.encode(rgb));
  chunk('IEND', []);
  return output.takeBytes();
}
