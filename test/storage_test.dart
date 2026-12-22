import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patchwork_studio/app/app.dart';
import 'package:patchwork_studio/data/stitch_catalog.dart';
import 'package:patchwork_studio/geometry/bezier.dart';
import 'package:patchwork_studio/models/fabric.dart';
import 'package:patchwork_studio/models/placement.dart';
import 'package:patchwork_studio/models/project.dart';
import 'package:patchwork_studio/models/sketch_line.dart';
import 'package:patchwork_studio/models/stitch_choice.dart';
import 'package:patchwork_studio/providers/arrange_provider.dart';
import 'package:patchwork_studio/providers/fabric_provider.dart';
import 'package:patchwork_studio/providers/sketch_provider.dart';
import 'package:patchwork_studio/providers/stitch_provider.dart';
import 'package:patchwork_studio/screens/sketch/sketch_screen.dart';
import 'package:patchwork_studio/services/storage.dart';

const _project = Project(
  id: 'p1',
  name: '봄 쿠션',
  kind: ProjectKind.cushion,
  widthCm: 45,
  heightCm: 45,
);

SavedProject _sample({DateTime? at, String id = 'p1'}) => SavedProject(
  project: _project.withId(id),
  updatedAt: at ?? DateTime(2026, 12, 22, 15, 30),
  lines: [
    SketchLine(
      id: 3,
      closed: false,
      anchors: const [Anchor(Point(0, 10)), Anchor(Point(45, 10))],
    ),
    SketchLine(
      id: 7,
      closed: true,
      anchors: const [
        Anchor(
          Point(20, 20),
          handleIn: Point(18, 22),
          handleOut: Point(22, 18),
        ),
        Anchor(Point(30, 30)),
        Anchor(Point(20, 30), handleOut: Point(19.5, 31)),
      ],
    ),
  ],
  fills: {
    'a': const Placement(
      fabricId: 'denim',
      offset: Point(1.5, 2),
      scale: 1.25,
      rotation: 0.3,
    ),
  },
  plans: {
    'A': {'a': const Placement(fabricId: 'pink-dots', offset: Point(0, 0))},
  },
  stitches: {
    'e1': const StitchChoice(
      style: StitchStyle.feather,
      threadColor: 0xFFB8716C,
      spacingMm: 7.5,
    ),
  },
);

void main() {
  group('작품을 글로 바꿨다가 되살리기', () {
    test('밑그림·배치·배치안·바느질이 그대로 돌아온다', () {
      final saved = _sample();
      final back = SavedProject.fromJson(
        jsonDecode(jsonEncode(saved.toJson())) as Map<String, Object?>,
      );
      expect(back.project.id, 'p1');
      expect(back.project.name, '봄 쿠션');
      expect(back.project.kind, ProjectKind.cushion);
      expect(back.updatedAt, saved.updatedAt);
      expect(back.lines.map((l) => l.id), [3, 7]);
      expect(back.lines[1].closed, isTrue);
      for (var i = 0; i < saved.lines.length; i++) {
        expect(back.lines[i].anchors, saved.lines[i].anchors);
      }
      expect(back.fills, saved.fills);
      expect(back.plans['A'], saved.plans['A']);
      expect(back.stitches, saved.stitches);
    });

    test('모르는 바느질 이름은 건너뛴다', () {
      final json = _sample().toJson();
      (json['stitches']! as Map)['e2'] = {
        'style': 'unknownStitch',
        'color': 1,
        'spacing': 2,
      };
      final back = SavedProject.fromJson(
        jsonDecode(jsonEncode(json)) as Map<String, Object?>,
      );
      expect(back.stitches.keys, ['e1']);
    });

    test('천도 사진째로 되살린다', () {
      final fabric = Fabric(
        id: 'photo-1',
        name: '할머니 셔츠',
        pattern: FabricPattern.photo,
        base: 0xFFEDE2CB,
        ink: 0xFFEDE2CB,
        photo: Uint8List.fromList([1, 2, 3]),
        photoWidthCm: 12.5,
      );
      final store = MemoryProjectStore()..saveFabric(fabric);
      final back = store.fabrics().single;
      expect(back.name, '할머니 셔츠');
      expect(back.pattern, FabricPattern.photo);
      expect(back.photo, [1, 2, 3]);
      expect(back.photoWidthCm, 12.5);
      store.deleteFabric('photo-1');
      expect(store.fabrics(), isEmpty);
    });
  });

  test('저장소는 최근에 고친 작품부터 돌려주고, 지울 수 있다', () {
    final store = MemoryProjectStore()
      ..save(_sample(id: 'old', at: DateTime(2026, 1, 1)))
      ..save(_sample(id: 'new', at: DateTime(2026, 12, 1)));
    expect(store.count, 2);
    expect(store.projects().map((p) => p.project.id), ['new', 'old']);
    store.delete('new');
    expect(store.projects().map((p) => p.project.id), ['old']);
  });

  testWidgets('그린 밑그림은 저장되고, 첫 화면에서 이어서 열면 되살아난다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryProjectStore()..save(_sample());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [projectStoreProvider.overrideWithValue(store)],
        child: const PatchworkApp(),
      ),
    );
    expect(find.text('이어서 만들기 · 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('continue-projects')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saved-p1')));
    await tester.pumpAndSettle();
    expect(find.byType(SketchScreen), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SketchScreen)),
    );
    expect(container.read(sketchProvider).lines.map((l) => l.id), [3, 7]);
    expect(container.read(arrangeProvider).fills.keys, ['a']);
    expect(container.read(arrangeProvider).saved.keys, ['A']);
    expect(container.read(stitchProvider).choices.keys, ['e1']);
    // 되살린 직후에도 저장된 내용이 빈 것으로 덮이지 않는다.
    expect(store.projects().single.lines, hasLength(2));

    // 새 선을 그으면 저장소에도 바로 들어간다.
    container.read(sketchProvider.notifier).addPath(const [
      Anchor(Point(0, 40)),
      Anchor(Point(45, 40)),
    ]);
    await tester.pump();
    expect(store.projects().single.lines, hasLength(3));
    expect(store.projects().single.lines.last.id, 8, reason: '이름표가 겹치지 않는다');
  });

  testWidgets('아무것도 안 한 새 작품은 저장하지 않고, 지운 작품은 목록에서 빠진다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryProjectStore()..save(_sample());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [projectStoreProvider.overrideWithValue(store)],
        child: const PatchworkApp(),
      ),
    );
    await tester.tap(find.text('쿠션 커버'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('밑그림 그리러 가기'));
    await tester.pumpAndSettle();
    expect(store.count, 1);
    await tester.tap(find.text('다른 작품 고르기'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('continue-projects')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지울래요'));
    await tester.pumpAndSettle();
    expect(store.count, 0);
    expect(find.text('아직 저장한 작품이 없어요.'), findsOneWidget);
  });

  testWidgets('저장해 둔 천은 서랍에 다시 들어 있다', (tester) async {
    final store = MemoryProjectStore()
      ..saveFabric(
        const Fabric(
          id: 'mine-1',
          name: '내 리넨',
          pattern: FabricPattern.linen,
          base: 0xFFEDE2CB,
          ink: 0xFFD5C5A6,
        ),
      );
    final container = ProviderContainer(
      overrides: [projectStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    expect(container.read(fabricDrawerProvider).mine.single.name, '내 리넨');
    container.read(fabricDrawerProvider.notifier).remove('mine-1');
    expect(store.fabrics(), isEmpty);
  });
}
