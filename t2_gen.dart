// Temporary generator: produces pre-processing variants of the OCR corpus so
// the parameters can be *measured* through the real harness instead of tuned
// by eye. Deleted once the winning parameters are known.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;

img.Image _v1(img.Image src) {
  var o = img.grayscale(src);
  o = img.copyResize(
    o,
    width: o.width * 2,
    height: o.height * 2,
    interpolation: img.Interpolation.cubic,
  );
  return img.normalize(o, min: 0, max: 255);
}

void main(List<String> args) {
  final corpus = args[0];
  final outBase = args[1];
  final manifest =
      jsonDecode(File('$corpus/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final entries = (manifest['entries'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  final conditions = <String>[
    'v1',
    'v3',
    'v2_r1_t35',
    'v2_r1_t50',
    'v2_r1_t65',
    'v2_r2_t50',
  ];
  for (final c in conditions) {
    Directory('$outBase/$c').createSync(recursive: true);
    final mm = Map<String, dynamic>.from(manifest);
    mm['entries'] = entries
        .map((e) => {...e, 'roi': [0.0, 0.0, 1.0, 1.0]})
        .toList();
    File('$outBase/$c/manifest.json').writeAsStringSync(jsonEncode(mm));
  }

  for (final e in entries) {
    final name = e['file'] as String;
    final decoded = img.decodeImage(File('$corpus/$name').readAsBytesSync());
    if (decoded == null) {
      stdout.writeln('SKIP undecodable $name');
      continue;
    }

    void write(String cond, img.Image im) => File('$outBase/$cond/$name')
        .writeAsBytesSync(img.encodeJpg(im, quality: 100));

    // Resume support: a fully generated photo is skipped so an interrupted
    // run does not have to redo the expensive blur passes.
    final already = conditions
        .every((c) => File('$outBase/$c/$name').existsSync());
    if (already) {
      stdout.writeln('skip $name');
      continue;
    }
    final base = _v1(img.bakeOrientation(decoded));

    write('v1', base);
    write('v3', img.invert(img.Image.from(base)));
    for (final t in [0.35, 0.50, 0.65]) {
      final tag = 'v2_r1_t${(t * 100).round()}';
      var o = img.gaussianBlur(img.Image.from(base), radius: 1);
      o = img.luminanceThreshold(o, threshold: t);
      write(tag, o);
    }
    var r2 = img.gaussianBlur(img.Image.from(base), radius: 2);
    r2 = img.luminanceThreshold(r2, threshold: 0.50);
    write('v2_r2_t50', r2);
    stdout.writeln('done $name');
  }
}
