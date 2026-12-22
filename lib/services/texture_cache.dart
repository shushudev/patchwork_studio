import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// 앱에 넣어 둔 질감 사진.
abstract final class Textures {
  /// 회색 부직포 결. 색을 입혀 여러 색 부직포로 쓴다.
  static const felt = 'assets/textures/app/felt_gray.jpg';

  /// 회색 리넨 결. 바탕 리넨색 위에 겹친다.
  static const linen = 'assets/textures/app/linen_gray.jpg';

  /// 천 글씨와 아플리케에 돌려 가며 입히는 천 사진들.
  static const fabrics = [
    'assets/textures/app/fabric_red_gingham.jpg',
    'assets/textures/app/fabric_blue_floral.jpg',
    'assets/textures/app/fabric_denim.jpg',
    'assets/textures/app/fabric_pink_plaid.jpg',
    'assets/textures/app/fabric_rust_plaid.jpg',
    'assets/textures/app/fabric_linen.jpg',
  ];
}

final _images = <String, ui.Image>{};
final _loading = <String, Future<ui.Image>>{};

/// 이미 읽어 둔 질감. 아직이면 null.
ui.Image? cachedTexture(String asset) => _images[asset];

/// 질감 사진을 한 번만 읽어 두고 다시 쓴다.
Future<ui.Image> loadTexture(String asset) => _loading[asset] ??= () async {
  final data = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  final image = (await codec.getNextFrame()).image;
  return _images[asset] = image;
}();

/// 질감 여러 장을 읽어 두고, 다 읽을 때마다 [onLoaded]를 부른다.
/// 이미 읽어 둔 것은 바로 [into]에 넣는다.
void loadTexturesInto(
  List<String> assets,
  Map<String, ui.Image> into,
  void Function() onLoaded,
) {
  for (final asset in assets) {
    final cached = cachedTexture(asset);
    if (cached != null) {
      into[asset] = cached;
    } else {
      loadTexture(asset).then((image) {
        into[asset] = image;
        onLoaded();
      });
    }
  }
}
