import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

const _scanner = MethodChannel('app.certy/scan');

Future<String> readCertificate(XFile file, {required bool pdf}) async {
  return await _scanner.invokeMethod<String>('recognize', {
        'path': file.path,
        'pdf': pdf,
      }) ??
      '';
}
