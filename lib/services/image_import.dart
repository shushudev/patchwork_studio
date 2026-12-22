import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// 카메라나 사진첩에서 사진 한 장을 가져온다. 그만두면 null.
abstract interface class PhotoPicker {
  Future<Uint8List?> pick(PhotoSource source);
}

class DevicePhotoPicker implements PhotoPicker {
  final _picker = ImagePicker();

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    // 크기와 화질을 정해 주면 아이폰의 HEIC 사진도 JPEG로 바꿔서 준다.
    final file = await _picker.pickImage(
      source: switch (source) {
        PhotoSource.camera => ImageSource.camera,
        PhotoSource.gallery => ImageSource.gallery,
      },
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    return file?.readAsBytes();
  }
}

/// 테스트에서는 가짜로 바꿔 끼운다.
final photoPickerProvider = Provider<PhotoPicker>((ref) => DevicePhotoPicker());
