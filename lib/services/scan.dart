import 'dart:async';

import 'package:file_selector/file_selector.dart';

import 'scan_mobile.dart' if (dart.library.js_interop) 'scan_web.dart';
import 'scan_parser.dart';

export 'scan_parser.dart' show ScanResult, parseCertificates;

const _types = XTypeGroup(
  label: '자격증',
  extensions: ['jpg', 'jpeg', 'png', 'pdf'],
  mimeTypes: ['image/jpeg', 'image/png', 'application/pdf'],
  uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'com.adobe.pdf'],
);

class BatchScan {
  const BatchScan({required this.records, required this.failedFiles});
  final List<ScanResult> records;
  final int failedFiles;
}

class ScanException implements Exception {
  const ScanException(this.message);
  final String message;

  @override
  String toString() => message;
}

Future<String> _read(XFile file) async {
  final extension = file.name.split('.').last.toLowerCase();
  if (!_types.extensions!.contains(extension)) {
    throw const ScanException('JPG, PNG 또는 PDF 파일을 선택해 주세요.');
  }
  if (await file.length() > 15 * 1024 * 1024) {
    throw const ScanException('15MB 이하의 파일을 선택해 주세요.');
  }
  final text = await readCertificate(
    file,
    pdf: extension == 'pdf',
  ).timeout(const Duration(seconds: 90));
  if (text.length > 100000) {
    throw const ScanException('내용이 너무 많아요. 자격증 부분만 잘라서 다시 시도해 주세요.');
  }
  return text;
}

/// Sequential OCR keeps the memory cost of rendering pages bounded. A
/// cancellation also discards the current in-flight result before returning.
Future<BatchScan?> scanCertificates({
  void Function(int done, int total)? onProgress,
  bool Function()? cancelled,
}) async {
  if (cancelled?.call() == true) return null;
  final List<XFile> files;
  try {
    files = await openFiles(acceptedTypeGroups: const [_types]);
  } catch (_) {
    throw const ScanException('파일을 선택할 수 없어요. 다시 시도해 주세요.');
  }
  try {
    if (files.isEmpty || cancelled?.call() == true) return null;
    if (files.length > 10) {
      throw const ScanException('한 번에 파일 10개까지 선택해 주세요.');
    }
    final records = <ScanResult>[];
    var failed = 0;
    onProgress?.call(0, files.length);
    for (final (index, file) in files.indexed) {
      if (cancelled?.call() == true) return null;
      try {
        final text = await _read(file);
        if (cancelled?.call() == true) return null;
        final drafts = parseCertificates(text);
        if (drafts.isEmpty) failed++;
        records.addAll(drafts);
      } on ScanException {
        if (files.length == 1) rethrow;
        failed++;
      } catch (_) {
        failed++;
      }
      if (cancelled?.call() == true) return null;
      if (records.length > 50) {
        throw const ScanException('한 번에 50건까지 가져올 수 있어요. 자료를 나눠서 선택해 주세요.');
      }
      onProgress?.call(index + 1, files.length);
    }
    if (cancelled?.call() == true) return null;
    return BatchScan(records: List.unmodifiable(records), failedFiles: failed);
  } finally {
    // Also release URLs for over-limit files and unprocessed selections.
    releaseSelection(files);
  }
}
