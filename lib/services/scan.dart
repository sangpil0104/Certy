import 'dart:async';

import 'package:file_selector/file_selector.dart';

import 'scan_mobile.dart' if (dart.library.js_interop) 'scan_web.dart';
import 'scan_parser.dart';

export 'scan_parser.dart' show ScanResult;

class ScanException implements Exception {
  const ScanException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The picker is launched before any asynchronous processing so a browser
/// considers this a direct user gesture. Only editable fields leave this API.
Future<ScanResult?> scanCertificate() async {
  const types = XTypeGroup(
    label: '자격증',
    extensions: ['jpg', 'jpeg', 'png', 'pdf'],
    mimeTypes: ['image/jpeg', 'image/png', 'application/pdf'],
    uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'com.adobe.pdf'],
  );
  try {
    final file = await openFile(acceptedTypeGroups: const [types]);
    if (file == null) return null;
    final extension = file.name.split('.').last.toLowerCase();
    if (!types.extensions!.contains(extension)) {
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
    final fields = parseCertificate(text);
    if (fields.isEmpty) {
      throw const ScanException(
        '자격 정보를 찾지 못했어요. 첫 페이지의 글씨가 선명한지 확인하거나 직접 입력해 주세요.',
      );
    }
    return fields;
  } on ScanException {
    rethrow;
  } on TimeoutException {
    throw const ScanException('인식 시간이 길어지고 있어요. 더 작은 파일로 다시 시도해 주세요.');
  } catch (_) {
    throw const ScanException('파일을 읽지 못했어요. 잠기지 않은 PDF나 선명한 이미지로 다시 시도해 주세요.');
  }
}
