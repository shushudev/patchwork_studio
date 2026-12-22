import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../models/fabric.dart';
import '../../providers/fabric_provider.dart';
import '../../widgets/cm_field.dart';
import '../../app/theme/vintage_colors.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/paper_background.dart';

/// 가져온 사진을 잘라 이름과 실제 크기를 붙여 천 서랍에 넣는 화면.
/// 넣으면 새 천의 id를 돌려준다.
class AddFabricScreen extends ConsumerStatefulWidget {
  const AddFabricScreen({super.key, required this.photo});

  final Uint8List photo;

  @override
  ConsumerState<AddFabricScreen> createState() => _AddFabricScreenState();
}

class _AddFabricScreenState extends ConsumerState<AddFabricScreen> {
  /// 잘라 낸 사진의 가장 긴 변. 너무 큰 사진은 줄여서 넣는다.
  static const _maxSide = 2048;

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: '내 천 ${ref.read(fabricDrawerProvider).mine.length + 1}',
  );
  final _width = TextEditingController();

  ui.Image? _image;
  bool _failed = false;
  bool _saving = false;

  /// 남길 부분. 사진 전체를 0~1로 본다.
  Rect _crop = const Rect.fromLTWH(0, 0, 1, 1);

  @override
  void initState() {
    super.initState();
    _decode();
  }

  Future<void> _decode() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.photo);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) return;
      setState(() => _image = frame.image);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _width.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final image = _image;
    if (image == null || _saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final source = Rect.fromLTRB(
      _crop.left * image.width,
      _crop.top * image.height,
      _crop.right * image.width,
      _crop.bottom * image.height,
    );
    final shrink = min(1.0, _maxSide / max(source.width, source.height));
    final width = max(1, (source.width * shrink).round());
    final height = max(1, (source.height * shrink).round());
    final cropped = await _draw(image, source, width, height);
    final png = await cropped.toByteData(format: ui.ImageByteFormat.png);
    final average = await _averageColor(cropped);

    final name = _name.text.trim();
    final fabric = Fabric(
      id: 'photo-${DateTime.now().microsecondsSinceEpoch}',
      name: name.isEmpty ? '내 천' : name,
      pattern: FabricPattern.photo,
      base: average,
      ink: average,
      photo: png!.buffer.asUint8List(),
      photoWidthCm: double.parse(_width.text),
    );
    ref.read(fabricDrawerProvider.notifier).add(fabric, cropped);
    if (mounted) Navigator.of(context).pop(fabric.id);
  }

  static Future<ui.Image> _draw(
    ui.Image image,
    Rect source,
    int width,
    int height,
  ) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      source,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    );
    return recorder.endRecording().toImage(width, height);
  }

  /// 사진을 한 점으로 줄여 평균색을 얻는다.
  static Future<int> _averageColor(ui.Image image) async {
    final dot = await _draw(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      1,
      1,
    );
    final bytes = await dot.toByteData();
    dot.dispose();
    if (bytes == null) return 0xFFEDE2CB;
    return 0xFF000000 |
        bytes.getUint8(0) << 16 |
        bytes.getUint8(1) << 8 |
        bytes.getUint8(2);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final image = _image;

    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('그만둘래요'),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _failed
                            ? Center(
                                child: Text(
                                  '이 사진은 열 수 없어요. 다른 사진을 골라 주세요.',
                                  style: text.bodyLarge,
                                ),
                              )
                            : image == null
                            ? const Center(child: CircularProgressIndicator())
                            : _CropArea(
                                image: image,
                                crop: _crop,
                                onChanged: (crop) =>
                                    setState(() => _crop = crop),
                              ),
                      ),
                      const SizedBox(width: 20),
                      _form(text),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(TextTheme text) {
    return SizedBox(
      width: 340,
      child: FeltPanel(
        seed: 71,
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: FabricLetters('새 천 넣기', fontSize: 30, seed: 27),
                      ),
                      const SizedBox(height: 4),
                      Text('네 귀퉁이를 끌어서 쓸 부분만 남겨 주세요.', style: text.bodyLarge),
                      const SizedBox(height: 22),
                      Text('이름', style: text.bodyMedium),
                      const SizedBox(height: 6),
                      TextFormField(
                        key: const Key('fabric-name'),
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [LengthLimitingTextInputFormatter(16)],
                      ),
                      const SizedBox(height: 18),
                      CmField(
                        key: const Key('fabric-width'),
                        label: '남긴 사진의 가로는 실제로 몇 cm인가요?',
                        controller: _width,
                        action: TextInputAction.done,
                        onSubmitted: _save,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '자를 대고 재 보거나 대충 적어도 괜찮아요. 무늬가 이 크기에 맞춰 들어가요.',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.pencilLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: SizedBox(
                width: double.infinity,
                child: FeltButton(
                  onPressed: _image == null || _saving ? null : _save,
                  label: _saving ? '넣는 중…' : '서랍에 넣기',
                  icon: Icons.inventory_2_rounded,
                  color: VintageColors.sage,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 사진 위에서 네 귀퉁이나 가운데를 끌어 남길 부분을 고른다.
class _CropArea extends StatefulWidget {
  const _CropArea({
    required this.image,
    required this.crop,
    required this.onChanged,
  });

  final ui.Image image;
  final Rect crop;
  final ValueChanged<Rect> onChanged;

  @override
  State<_CropArea> createState() => _CropAreaState();
}

enum _Grip { topLeft, topRight, bottomLeft, bottomRight, middle }

class _CropAreaState extends State<_CropArea> {
  static const _gripRadius = 32.0;
  static const _minSize = 0.05;

  _Grip? _grip;
  Rect _photo = Rect.zero;

  /// 끄는 동안의 범위. 화면이 다시 그려지기 전에 움직임이 여러 번 와도 빠짐없이 더한다.
  Rect _working = const Rect.fromLTWH(0, 0, 1, 1);

  Rect _onScreen(Rect crop) => Rect.fromLTRB(
    _photo.left + crop.left * _photo.width,
    _photo.top + crop.top * _photo.height,
    _photo.left + crop.right * _photo.width,
    _photo.top + crop.bottom * _photo.height,
  );

  void _start(Offset at) {
    _working = widget.crop;
    final box = _onScreen(_working);
    final corners = {
      _Grip.topLeft: box.topLeft,
      _Grip.topRight: box.topRight,
      _Grip.bottomLeft: box.bottomLeft,
      _Grip.bottomRight: box.bottomRight,
    };
    _grip = null;
    for (final MapEntry(:key, :value) in corners.entries) {
      if ((value - at).distance <= _gripRadius) _grip = key;
    }
    if (_grip == null && box.contains(at)) _grip = _Grip.middle;
  }

  void _move(Offset delta) {
    final grip = _grip;
    if (grip == null) return;
    final dx = delta.dx / _photo.width, dy = delta.dy / _photo.height;
    final c = _working;
    var left = c.left, top = c.top, right = c.right, bottom = c.bottom;
    switch (grip) {
      case _Grip.middle:
        final x = dx.clamp(-left, 1 - right), y = dy.clamp(-top, 1 - bottom);
        left += x;
        right += x;
        top += y;
        bottom += y;
      case _Grip.topLeft:
        left = (left + dx).clamp(0.0, right - _minSize);
        top = (top + dy).clamp(0.0, bottom - _minSize);
      case _Grip.topRight:
        right = (right + dx).clamp(left + _minSize, 1.0);
        top = (top + dy).clamp(0.0, bottom - _minSize);
      case _Grip.bottomLeft:
        left = (left + dx).clamp(0.0, right - _minSize);
        bottom = (bottom + dy).clamp(top + _minSize, 1.0);
      case _Grip.bottomRight:
        right = (right + dx).clamp(left + _minSize, 1.0);
        bottom = (bottom + dy).clamp(top + _minSize, 1.0);
    }
    _working = Rect.fromLTRB(left, top, right, bottom);
    widget.onChanged(_working);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = Size(
          max(constraints.maxWidth - _gripRadius * 2, 1),
          max(constraints.maxHeight - _gripRadius * 2, 1),
        );
        final image = widget.image;
        final scale = min(area.width / image.width, area.height / image.height);
        final size = Size(image.width * scale, image.height * scale);
        _photo =
            Offset(
              (constraints.maxWidth - size.width) / 2,
              (constraints.maxHeight - size.height) / 2,
            ) &
            size;
        return GestureDetector(
          key: const Key('crop-area'),
          behavior: HitTestBehavior.opaque,
          // 누른 자리부터 바로 따라오게 해서 귀퉁이가 손가락에서 밀리지 않게 한다.
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (details) => _start(details.localPosition),
          onPanUpdate: (details) => _move(details.delta),
          onPanEnd: (_) => _grip = null,
          child: CustomPaint(
            size: Size.infinite,
            painter: _CropPainter(
              image: image,
              photo: _photo,
              box: _onScreen(widget.crop),
            ),
          ),
        );
      },
    );
  }
}

class _CropPainter extends CustomPainter {
  const _CropPainter({
    required this.image,
    required this.photo,
    required this.box,
  });

  final ui.Image image;
  final Rect photo;
  final Rect box;

  @override
  void paint(Canvas canvas, Size size) {
    paintImage(canvas: canvas, rect: photo, image: image, fit: BoxFit.fill);
    // 잘려 나갈 부분은 흐리게 덮는다.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(photo),
        Path()..addRect(box),
      ),
      Paint()..color = AppColors.paper.withValues(alpha: 0.75),
    );
    canvas.drawRect(
      box,
      Paint()
        ..color = AppColors.pencil
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (final corner in [
      box.topLeft,
      box.topRight,
      box.bottomLeft,
      box.bottomRight,
    ]) {
      canvas.drawCircle(corner, 11, Paint()..color = AppColors.pink);
      canvas.drawCircle(
        corner,
        11,
        Paint()
          ..color = AppColors.pencil
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_CropPainter oldDelegate) =>
      oldDelegate.box != box ||
      oldDelegate.photo != photo ||
      oldDelegate.image != image;
}
