import 'dart:js_interop';

import 'package:file_selector/file_selector.dart';
import 'package:web/web.dart' as web;

@JS('certyScan')
external JSPromise<JSString> _recognize(JSUint8Array bytes, JSBoolean pdf);

Future<String> readCertificate(XFile file, {required bool pdf}) async {
  final bytes = await file.readAsBytes();
  final text = await _recognize(bytes.toJS, pdf.toJS).toDart;
  return text.toDart;
}

void releaseSelection(List<XFile> files) {
  for (final file in files) {
    if (file.path.startsWith('blob:')) web.URL.revokeObjectURL(file.path);
  }
}
