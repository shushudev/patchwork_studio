import 'dart:math';

import 'bezier.dart';
import 'segment.dart';

/// 밑그림에 놓을 수 있는 도형.
enum ShapeKind {
  circle('원'),
  heart('하트'),
  star('별'),
  hexagon('육각형'),
  flower('꽃');

  const ShapeKind(this.label);

  final String label;

  /// 도형 본래의 가로 ÷ 세로.
  double get aspect {
    final b = anchorsBounds(_unit(this), closed: true);
    return b.width / b.height;
  }
}

/// [box] 안에 꽉 차게(가로세로 비율은 [box]를 따름) 놓은 도형의 점들.
List<Anchor> shapeAnchors(ShapeKind kind, Rectangle<double> box) {
  final unit = _unit(kind);
  final b = anchorsBounds(unit, closed: true);
  final sx = box.width / b.width, sy = box.height / b.height;
  Point<double> map(Point<double> p) =>
      Point(box.left + (p.x - b.left) * sx, box.top + (p.y - b.top) * sy);
  return [
    for (final a in unit)
      Anchor(
        map(a.point),
        handleIn: a.handleIn == null ? null : map(a.handleIn!),
        handleOut: a.handleOut == null ? null : map(a.handleOut!),
      ),
  ];
}

/// [from]에서 [to]까지 끈 만큼, 도형 비율을 지켜 [from] 쪽 귀퉁이에서 펼친 네모.
Rectangle<double> shapeBoxFromDrag(
  ShapeKind kind,
  Point<double> from,
  Point<double> to,
) {
  final aspect = kind.aspect;
  final dx = to.x - from.x, dy = to.y - from.y;
  final width = max(dx.abs(), dy.abs() * aspect);
  final height = width / aspect;
  return Rectangle(
    dx < 0 ? from.x - width : from.x,
    dy < 0 ? from.y - height : from.y,
    width,
    height,
  );
}

/// [center]를 가운데로, 긴 쪽이 [size]인 네모.
Rectangle<double> shapeBoxAround(
  ShapeKind kind,
  Point<double> center,
  double size,
) {
  final aspect = kind.aspect;
  final width = aspect >= 1 ? size : size * aspect;
  final height = width / aspect;
  return Rectangle(center.x - width / 2, center.y - height / 2, width, height);
}

/// 선분들을 감싸는 네모.
Rectangle<double> pathBounds(List<Segment> segments) {
  var left = double.infinity, top = double.infinity;
  var right = -double.infinity, bottom = -double.infinity;
  for (final s in segments) {
    for (final p in [s.start, s.end]) {
      left = min(left, p.x);
      top = min(top, p.y);
      right = max(right, p.x);
      bottom = max(bottom, p.y);
    }
  }
  if (left > right) return const Rectangle(0, 0, 0, 0);
  return Rectangle(left, top, right - left, bottom - top);
}

Point<double> _polar(double r, double degrees) {
  final a = degrees * pi / 180;
  return Point(r * cos(a), r * sin(a));
}

/// 가운데가 (0,0)인 도형. y는 아래로 커진다.
List<Anchor> _unit(ShapeKind kind) {
  switch (kind) {
    case ShapeKind.circle:
      const k = 0.5523;
      return const [
        Anchor(Point(1, 0), handleIn: Point(1, -k), handleOut: Point(1, k)),
        Anchor(Point(0, 1), handleIn: Point(k, 1), handleOut: Point(-k, 1)),
        Anchor(Point(-1, 0), handleIn: Point(-1, k), handleOut: Point(-1, -k)),
        Anchor(Point(0, -1), handleIn: Point(-k, -1), handleOut: Point(k, -1)),
      ];
    case ShapeKind.heart:
      return const [
        // 아래 뾰족한 끝
        Anchor(
          Point(0, 1),
          handleIn: Point(-0.3, 0.7),
          handleOut: Point(0.3, 0.7),
        ),
        Anchor(
          Point(1, -0.3),
          handleIn: Point(1, 0.15),
          handleOut: Point(1, -0.85),
        ),
        // 위쪽 오목한 곳
        Anchor(
          Point(0, -0.55),
          handleIn: Point(0.2, -1.1),
          handleOut: Point(-0.2, -1.1),
        ),
        Anchor(
          Point(-1, -0.3),
          handleIn: Point(-1, -0.85),
          handleOut: Point(-1, 0.15),
        ),
      ];
    case ShapeKind.star:
      return [
        for (var i = 0; i < 10; i++)
          Anchor(_polar(i.isEven ? 1 : 0.42, -90 + i * 36.0)),
      ];
    case ShapeKind.hexagon:
      return [for (var i = 0; i < 6; i++) Anchor(_polar(1, -90 + i * 60.0))];
    case ShapeKind.flower:
      // 꽃잎 끝은 둥글게, 꽃잎 사이는 오목하게 꺾는다.
      const petals = 6;
      const step = 360.0 / petals;
      return [
        for (var i = 0; i < petals; i++) ...[
          Anchor(
            _polar(1, -90 + i * step),
            handleIn: _polar(1, -90 + i * step) + _polar(0.42, i * step + 180),
            handleOut: _polar(1, -90 + i * step) + _polar(0.42, i * step),
          ),
          Anchor(_polar(0.62, -90 + (i + 0.5) * step)),
        ],
      ];
  }
}
