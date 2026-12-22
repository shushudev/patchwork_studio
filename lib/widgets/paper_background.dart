import 'package:flutter/material.dart';

import 'felt/linen_background.dart';

/// 화면 바탕. 리넨 사진 결 위에 아주 옅은 비네팅을 얹는다.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LinenBackground(child: child);
}
