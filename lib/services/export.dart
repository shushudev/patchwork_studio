import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// 만든 파일을 공유 창으로 내보낸다. 웹에서 공유를 못 하면 내려받는다.
class ExportService {
  const ExportService();

  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    String? text,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
        fileNameOverrides: [fileName],
        text: text,
        sharePositionOrigin: origin,
        downloadFallbackEnabled: true,
      ),
    );
  }
}

/// 테스트에서는 바꿔 끼워 실제 공유 창을 열지 않는다.
final exportServiceProvider = Provider<ExportService>(
  (ref) => const ExportService(),
);
