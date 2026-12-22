import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/texture_cache.dart';

/// 천 조각을 글자 모양으로 오려 붙인 제목.
///
/// 글자마다 다른 천 사진을 입히고, 조금씩 기울이고 들쭉날쭉하게 놓는다.
/// `assets/letters/<글자>.png`가 있으면 그 그림을 먼저 쓴다.
/// 모양은 [seed]로 정해져 다시 그려도 흔들리지 않는다.
class FabricLetters extends StatefulWidget {
  const FabricLetters(
    this.text, {
    super.key,
    this.fontSize = 40,
    this.seed = 0,
  });

  final String text;
  final double fontSize;
  final int seed;

  @override
  State<FabricLetters> createState() => _FabricLettersState();
}

/// 직접 만든 글자 그림 목록(앱 전체에서 한 번만 읽는다).
Future<Set<String>>? _letterPictures;

Future<Set<String>> _loadLetterPictures() async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return {
    for (final asset in manifest.listAssets())
      if (asset.startsWith('assets/letters/')) asset,
  };
}

class _FabricLettersState extends State<FabricLetters> {
  final _fabrics = <String, ui.Image>{};
  Set<String> _pictures = const {};

  @override
  void initState() {
    super.initState();
    for (final asset in Textures.fabrics) {
      final cached = cachedTexture(asset);
      if (cached != null) {
        _fabrics[asset] = cached;
      } else {
        loadTexture(asset).then((image) {
          if (mounted) setState(() => _fabrics[asset] = image);
        });
      }
    }
    (_letterPictures ??= _loadLetterPictures()).then((found) {
      if (mounted && found.isNotEmpty) setState(() => _pictures = found);
    });
  }

  @override
  Widget build(BuildContext context) {
    final letters = widget.text.runes.map(String.fromCharCode).toList();
    final size = widget.fontSize;
    final children = <Widget>[];
    var fabricIndex = widget.seed;
    for (var i = 0; i < letters.length; i++) {
      final letter = letters[i];
      if (letter.trim().isEmpty) {
        children.add(SizedBox(width: size * 0.28));
        continue;
      }
      final random = Random(widget.seed * 101 + i * 7919);
      final angle = (random.nextDouble() * 12 - 6) * pi / 180;
      final lift = (2 + random.nextDouble() * 2) * (random.nextBool() ? 1 : -1);
      final asset = Textures.fabrics[fabricIndex++ % Textures.fabrics.length];
      final picture = 'assets/letters/$letter.png';
      children.add(
        Transform.translate(
          offset: Offset(0, lift),
          child: Transform.rotate(
            angle: angle,
            child: _pictures.contains(picture)
                ? Image.asset(picture, height: size * 1.25)
                : _FabricLetter(
                    letter: letter,
                    size: size,
                    fabric: _fabrics[asset],
                    fabricShift: Offset(
                      random.nextDouble() * 600,
                      random.nextDouble() * 600,
                    ),
                  ),
          ),
        ),
      );
    }

    return Semantics(
      label: widget.text,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 글자를 하나씩 그려도 문장 전체로 찾을 수 있도록 보이지 않는 글을 둔다.
          ExcludeSemantics(
            child: Text(
              widget.text,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Jua',
                fontSize: size * 0.9,
                color: Colors.transparent,
              ),
            ),
          ),
          ExcludeSemantics(
            child: Row(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ],
      ),
    );
  }
}

/// 천 한 조각으로 오린 글자 하나.
class _FabricLetter extends StatelessWidget {
  const _FabricLetter({
    required this.letter,
    required this.size,
    required this.fabric,
    required this.fabricShift,
  });

  final String letter;
  final double size;
  final ui.Image? fabric;
  final Offset fabricShift;

  static const _cream = Color(0xFFFBF6EC);
  static const _ink = Color(0xFF3B2F2A);

  TextStyle get _base => TextStyle(
    fontFamily: 'Jua',
    fontSize: size,
    height: 1.15,
    fontFamilyFallback: const ['serif'],
  );

  @override
  Widget build(BuildContext context) {
    final image = fabric;
    final Paint fill;
    if (image == null) {
      fill = Paint()..color = const Color(0xFFC98B86);
    } else {
      // 천 사진 1024px이 글자 몇 개를 덮을 만큼 줄여서 입힌다.
      final scale = size * 6 / image.width;
      fill = Paint()
        // 연한 천도 리넨 바탕 위에서 읽히도록 조금 진하게 누른다.
        ..colorFilter = const ColorFilter.matrix([
          0.92, 0, 0, 0, -14, //
          0, 0.9, 0, 0, -16, //
          0, 0, 0.9, 0, -16, //
          0, 0, 0, 1, 0, //
        ])
        ..shader = ImageShader(
          image,
          TileMode.mirror,
          TileMode.mirror,
          Float64List.fromList([
            scale, 0, 0, 0, //
            0, scale, 0, 0, //
            0, 0, 1, 0, //
            -fabricShift.dx * scale, -fabricShift.dy * scale, 0, 1, //
          ]),
          filterQuality: FilterQuality.medium,
        );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size * 0.015),
      child: Stack(
        children: [
          // 가위로 오린 흰 테두리 + 아래 그림자.
          Text(
            letter,
            style: _base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.13
                ..strokeJoin = StrokeJoin.round
                ..color = _cream,
              shadows: [
                Shadow(
                  color: _ink.withValues(alpha: 0.35),
                  offset: Offset(size * 0.02, size * 0.06),
                  blurRadius: size * 0.08,
                ),
              ],
            ),
          ),
          Text(letter, style: _base.copyWith(foreground: fill)),
          // 천 가장자리가 살짝 어둡게 보이도록.
          Text(
            letter,
            style: _base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.03
                ..color = _ink.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}
