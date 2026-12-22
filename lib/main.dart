import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  // 앱에 넣은 글꼴의 라이선스를 앱 정보 화면에 함께 보여 준다.
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Gowun Batang', 'GowunBatang-OFL.txt'),
      ('Gaegu', 'Gaegu-OFL.txt'),
      ('Jua', 'Jua-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
  runApp(const ProviderScope(child: PatchworkApp()));
}
