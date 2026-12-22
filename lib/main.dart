import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hive_ce_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'services/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  // 작품과 천은 기기 안에만 저장한다. 저장소를 못 열면 이번에는 저장 없이 연다.
  ProjectStore store;
  try {
    await Hive.initFlutter('jogakjogak');
    store = await HiveProjectStore.open();
  } on Object catch (error) {
    debugPrint('저장소를 열지 못했어요: $error');
    store = MemoryProjectStore();
  }
  runApp(
    ProviderScope(
      overrides: [projectStoreProvider.overrideWithValue(store)],
      child: const PatchworkApp(showSplash: true),
    ),
  );
}
