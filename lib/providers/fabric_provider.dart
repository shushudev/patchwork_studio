import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:typed_data';

import '../models/fabric.dart';
import '../services/storage.dart';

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

/// 내가 넣은 천은 기기에 저장해 두고, 앱을 열 때 다시 읽는다.
final fabricDrawerProvider =
    NotifierProvider<FabricDrawerNotifier, FabricDrawer>(
      FabricDrawerNotifier.new,
    );

class FabricDrawerNotifier extends Notifier<FabricDrawer> {
  @override
  FabricDrawer build() {
    final saved = ref.read(projectStoreProvider).fabrics();
    for (final fabric in saved) {
      if (fabric.photo case final photo?) _decode(fabric.id, photo);
    }
    return FabricDrawer(mine: saved);
  }

  /// 저장해 둔 사진을 다시 그림으로 읽어 둔다. 그동안은 바탕색으로 보인다.
  Future<void> _decode(String id, Uint8List photo) async {
    try {
      final codec = await ui.instantiateImageCodec(photo);
      final image = (await codec.getNextFrame()).image;
      if (state.mine.any((f) => f.id == id)) {
        state = FabricDrawer(
          mine: state.mine,
          images: {...state.images, id: image},
        );
      }
    } on Object {
      // 읽지 못한 사진은 바탕색으로만 보여 준다.
    }
  }

  void add(Fabric fabric, ui.Image image) {
    ref.read(projectStoreProvider).saveFabric(fabric);
    state = FabricDrawer(
      mine: [fabric, ...state.mine],
      images: {...state.images, fabric.id: image},
    );
  }

  void remove(String id) {
    ref.read(projectStoreProvider).deleteFabric(id);
    _remove(id);
  }

  void _remove(String id) => state = FabricDrawer(
    mine: [
      for (final fabric in state.mine)
        if (fabric.id != id) fabric,
    ],
    images: {...state.images}..remove(id),
  );
}
