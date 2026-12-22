import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fabric.dart';

/// 천 서랍: 내가 넣은 천(최근 것부터)과 기본 천.
class FabricDrawer {
  const FabricDrawer({this.mine = const [], this.images = const {}});

  final List<Fabric> mine;

  /// 사진 천의 그림. 무늬를 칠할 때 쓴다.
  final Map<String, ui.Image> images;

  List<Fabric> get all => [...mine, ...builtInFabrics];

  Fabric? byId(String? id) {
    for (final fabric in all) {
      if (fabric.id == id) return fabric;
    }
    return null;
  }
}

/// 아직 기기에 저장하지 않아서 앱을 끄면 내가 넣은 천은 사라진다.
final fabricDrawerProvider =
    NotifierProvider<FabricDrawerNotifier, FabricDrawer>(
      FabricDrawerNotifier.new,
    );

class FabricDrawerNotifier extends Notifier<FabricDrawer> {
  @override
  FabricDrawer build() => const FabricDrawer();

  void add(Fabric fabric, ui.Image image) => state = FabricDrawer(
    mine: [fabric, ...state.mine],
    images: {...state.images, fabric.id: image},
  );

  void remove(String id) => state = FabricDrawer(
    mine: [
      for (final fabric in state.mine)
        if (fabric.id != id) fabric,
    ],
    images: {...state.images}..remove(id),
  );
}
