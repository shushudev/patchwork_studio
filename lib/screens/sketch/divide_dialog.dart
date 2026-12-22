import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../geometry/divide.dart';
import '../../models/project.dart';

/// 틀을 가로·세로 몇 칸으로 똑같이 나눌지 고르는 창. 고르면 나눌 선들을 돌려준다.
class DivideDialog extends StatefulWidget {
  const DivideDialog({
    super.key,
    required this.project,
    required this.hasLines,
  });

  final Project project;

  /// 이미 그은 선이 있으면 지워진다고 알려 준다.
  final bool hasLines;

  @override
  State<DivideDialog> createState() => _DivideDialogState();
}

class _DivideDialogState extends State<DivideDialog> {
  static const _maxCount = 30;

  late final _squares = squareDivisions(
    widget.project.widthCm,
    widget.project.heightCm,
    maxCount: _maxCount,
  );
  late Division _division = _squares.isEmpty
      ? (columns: 2, rows: 2)
      : _squares.firstWhere(
          (d) => d.columns * d.rows >= 4,
          orElse: () => _squares.first,
        );

  double get _cellWidth => widget.project.widthCm / _division.columns;
  double get _cellHeight => widget.project.heightCm / _division.rows;
  bool get _isSquare => (_cellWidth - _cellHeight).abs() < 1e-6;

  void _set({int? columns, int? rows}) => setState(
    () => _division = (
      columns: (columns ?? _division.columns).clamp(1, _maxCount),
      rows: (rows ?? _division.rows).clamp(1, _maxCount),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final project = widget.project;
    final count = _division.columns * _division.rows;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('똑같이 나눠 볼까요?', style: text.headlineSmall),
                    const SizedBox(height: 4),
                    Text('가로와 세로를 몇 칸으로 나눌지 골라 주세요.', style: text.bodyLarge),
                    const SizedBox(height: 18),
                    Text('딱 맞는 정사각형', style: text.bodyMedium),
                    const SizedBox(height: 8),
                    if (_squares.isEmpty)
                      Text(
                        '이 크기는 딱 맞는 정사각형으로 나누기 어려워요. 칸 수를 직접 골라 보세요.',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.pencilLight,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final square in _squares.take(8))
                            ChoiceChip(
                              label: Text(
                                '${square.columns} × ${square.rows} · '
                                '${formatCm(project.widthCm / square.columns)}cm',
                              ),
                              selected: square == _division,
                              showCheckmark: false,
                              selectedColor: AppColors.pink,
                              backgroundColor: AppColors.paper,
                              shape: const StadiumBorder(
                                side: BorderSide(color: AppColors.line),
                              ),
                              onSelected: (_) =>
                                  setState(() => _division = square),
                            ),
                        ],
                      ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _Counter(
                            label: '가로',
                            keyPrefix: 'divide-columns',
                            value: _division.columns,
                            max: _maxCount,
                            onChanged: (v) => _set(columns: v),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _Counter(
                            label: '세로',
                            keyPrefix: 'divide-rows',
                            value: _division.rows,
                            max: _maxCount,
                            onChanged: (v) => _set(rows: v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 170,
                          maxWidth: 360,
                        ),
                        child: AspectRatio(
                          aspectRatio: project.widthCm / project.heightCm,
                          child: CustomPaint(
                            painter: _PreviewPainter(_division),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '한 칸 ${formatSize(_cellWidth, _cellHeight)}'
                      '${_isSquare ? ' 정사각형' : ''} · 모두 $count조각',
                      key: const Key('divide-summary'),
                      style: text.titleLarge?.copyWith(fontSize: 18),
                      textAlign: TextAlign.center,
                    ),
                    if (widget.hasLines) ...[
                      const SizedBox(height: 6),
                      Text(
                        '지금 그린 선은 지우고 새로 나눠요. 되돌리기로 돌아올 수 있어요.',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.pencilLight,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 12, 32, 24),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('그만둘래요'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(
                      divisionLines(
                        project.widthCm,
                        project.heightCm,
                        _division,
                      ),
                    ),
                    child: const Text('이렇게 나누기'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.keyPrefix,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String keyPrefix;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
      child: Row(
        children: [
          IconButton(
            key: Key('$keyPrefix-minus'),
            tooltip: '$label 한 칸 줄이기',
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('$label $value칸', style: text.titleLarge),
            ),
          ),
          IconButton(
            key: Key('$keyPrefix-plus'),
            tooltip: '$label 한 칸 늘리기',
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter(this.division);

  final Division division;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.card);
    final line = Paint()
      ..color = AppColors.pencil
      ..strokeWidth = 1.5;
    for (var i = 1; i < division.columns; i++) {
      final x = size.width * i / division.columns;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var j = 1; j < division.rows; j++) {
      final y = size.height * j / division.rows;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    canvas.drawRect(
      rect,
      Paint()
        ..color = AppColors.pencil
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.division != division;
}
