import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

const _scanner = MethodChannel('app.certy/scan');

// The OS owns these paths. They may refer to the user's original document.
void releaseSelection(List<XFile> files) {}

Future<String> readCertificate(XFile file, {required bool pdf}) async {
  return await _scanner.invokeMethod<String>('recognize', {
        'path': file.path,
        'pdf': pdf,
      }) ??
      '';
}
