import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/geometry/segment.dart';
import 'package:patchwork_studio/providers/arrange_provider.dart';
import 'package:patchwork_studio/providers/fabric_provider.dart';
import 'package:patchwork_studio/providers/sketch_provider.dart';
import 'package:patchwork_studio/screens/arrange/arrange_canvas.dart';
import 'package:patchwork_studio/widgets/felt/felt_button.dart';
import 'package:patchwork_studio/services/image_import.dart';

class _FakePicker implements PhotoPicker {
  _FakePicker(this.result);

  final Future<Uint8List?> Function() result;
  final asked = <PhotoSource>[];

  @override
  Future<Uint8List?> pick(PhotoSource source) {
    asked.add(source);
    return result();
  }
}

/// 왼쪽 절반은 파랑, 오른쪽 절반은 빨강인 40×20 사진.
Future<Uint8List> _photo(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 20, 20),
          Paint()..color = const Color(0xFF0000FF),
        )
        ..drawRect(
          const Rect.fromLTWH(20, 0, 20, 20),
          Paint()..color = const Color(0xFFFF0000),
        );
      final image = await recorder.endRecording().toImage(40, 20);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    }))!;

/// 사진을 읽고 자르는 일은 실제 시간이 걸려서 잠깐 기다린다.
Future<void> _settleImages(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).last));

/// 십자선 네 조각짜리 쿠션 커버의 천 대 보기 화면을 연다.
Future<_FakePicker> _openArrange(
  WidgetTester tester,
  Future<Uint8List?> Function() photo,
) async {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final picker = _FakePicker(photo);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [photoPickerProvider.overrideWithValue(picker)],
      child: const PatchworkApp(),
    ),
  );
  await _tapText(tester, '쿠션 커버');
  await _tapText(tester, '밑그림 그리러 가기');
  _container(tester).read(sketchProvider.notifier).replaceLines(const [
    Segment(Point(15, 0), Point(15, 45)),
    Segment(Point(0, 20), Point(45, 20)),
  ]);
  await tester.pump();
  await _tapText(tester, '조각 나누기');
  await _tapText(tester, '천 대 보기');
  return picker;
}

Offset _arrangeAt(WidgetTester tester, double x, double y) {
  final paper = find.byKey(const Key('arrange-paper'));
  final painter = tester.widget<CustomPaint>(paper).painter! as ArrangePainter;
  return tester.getTopLeft(paper) + painter.view.toScreen(Point(x, y));
}

void main() {
  testWidgets('사진첩에서 고른 사진을 잘라 이름과 실제 크기를 붙여 넣는다', (tester) async {
    final bytes = await _photo(tester);
    final picker = await _openArrange(tester, () async => bytes);

    await _tapText(tester, '천 추가');
    expect(find.text('사진 찍기'), findsOneWidget);
    // 사진을 읽는 동안 진행 표시가 돌아서 화면이 멈추길 기다리지 않는다.
    await tester.tap(find.text('사진첩에서 고르기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _settleImages(tester);
    expect(picker.asked, [PhotoSource.gallery]);
    expect(find.text('새 천 넣기'), findsOneWidget);

    // 오른쪽 위 귀퉁이를 왼쪽으로 끌어 파란 절반만 남긴다.
    final area = tester.getRect(find.byKey(const Key('crop-area')));
    final photoWidth = min(area.width - 64, (area.height - 64) * 2);
    final topRight = area.center + Offset(photoWidth / 2, -photoWidth / 4);
    await tester.dragFrom(topRight, Offset(-photoWidth / 2, 0));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('fabric-name')), '엄마 원피스');
    await tester.tap(find.text('서랍에 넣기'));
    await tester.pump();
    expect(find.text('몇 cm인지 적어 주세요'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('fabric-width')),
        matching: find.byType(TextFormField),
      ),
      '25',
    );
    await tester.tap(find.text('서랍에 넣기'));
    await _settleImages(tester);

    expect(find.text('천 대 보기'), findsNothing);
    expect(find.text('엄마 원피스'), findsOneWidget);
    final drawer = _container(tester).read(fabricDrawerProvider);
    final fabric = drawer.mine.single;
    expect(fabric.photoWidthCm, 25);
    expect(drawer.images[fabric.id]!.width, 20, reason: '파란 절반만 남았다');
    expect(fabric.base, 0xFF0000FF, reason: '평균색도 파랑');
    expect(_container(tester).read(arrangeProvider).selectedId, fabric.id);

    // 고른 채로 조각을 누르면 맞추기 창을 거쳐 들어간다.
    await tester.tapAt(_arrangeAt(tester, 5, 5));
    await tester.pumpAndSettle();
    expect(
      find.text('엄마 원피스 천을 끌어서 옮기고, 두 손가락으로 키우거나 돌려 보세요.'),
      findsOneWidget,
    );
    await _tapText(tester, '이대로 놓기');
    expect(
      _container(tester).read(arrangeProvider).fills.values.single.fabricId,
      fabric.id,
    );
    await tester.pump(const Duration(seconds: 1));

    // 길게 누르면 서랍에서 뺄 수 있고, 놓았던 조각은 비워진다.
    await tester.longPress(find.text('엄마 원피스'));
    await tester.pumpAndSettle();
    await _tapText(tester, '뺄래요');
    expect(find.text('엄마 원피스'), findsNothing);
    expect(_container(tester).read(fabricDrawerProvider).mine, isEmpty);
    expect(_container(tester).read(arrangeProvider).selectedId, isNull);
  });

  testWidgets('사진 고르기를 그만두면 아무 일도 없다', (tester) async {
    await _openArrange(tester, () async => null);
    await _tapText(tester, '천 추가');
    await _tapText(tester, '사진 찍기');
    expect(find.text('새 천 넣기'), findsNothing);
  });

  testWidgets('사진 접근이 막혀 있으면 알려 준다', (tester) async {
    await _openArrange(
      tester,
      () => Future.error(PlatformException(code: 'photo_access_denied')),
    );
    await _tapText(tester, '천 추가');
    await _tapText(tester, '사진첩에서 고르기');
    expect(find.textContaining('설정에서 카메라와 사진 접근을 허락해 주세요'), findsOneWidget);
  });

  testWidgets('열 수 없는 파일이면 알려 준다', (tester) async {
    await _openArrange(tester, () async => Uint8List.fromList([1, 2, 3]));
    await _tapText(tester, '천 추가');
    // 사진을 읽는 동안 진행 표시가 돌아서 화면이 멈추길 기다리지 않는다.
    await tester.tap(find.text('사진첩에서 고르기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _settleImages(tester);
    expect(find.text('이 사진은 열 수 없어요. 다른 사진을 골라 주세요.'), findsOneWidget);
    expect(
      tester.widget<FeltButton>(find.byType(FeltButton)).onPressed,
      isNull,
    );
  });
}
