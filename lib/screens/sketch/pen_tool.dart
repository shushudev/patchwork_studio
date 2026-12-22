import 'dart:math';

import 'dart:ui' show VoidCallback;

import '../../geometry/bezier.dart';
import '../../models/sketch_line.dart';

/// 그리던 곡선을 다루는 두 버튼(한 점 지우기, 다 그렸어요)이 부를 일.
typedef PenDraftActions = ({VoidCallback removeLast, VoidCallback finish});

/// 곡선 펜으로 누른 곳이 무엇이었는지.
enum PenTap { added, close, finish }

/// 곡선 펜으로 그리고 있는, 아직 저장하지 않은 선.
///
/// 톡 누르면 꺾인 점, 누른 채 끌면 양쪽 손잡이가 있는 둥근 점이 생긴다.
/// 첫 점을 다시 누르면 닫히고, 마지막 점을 다시 누르면 열린 채로 끝난다.
class PenDraft {
  final anchors = <Anchor>[];
  bool _placing = false;

  bool get isEmpty => anchors.isEmpty;

  /// [at]은 누른 자리, [place]는 스냅한 뒤 점을 놓을 자리.
  PenTap down(
    Point<double> at, {
    required Point<double> place,
    required double near,
  }) {
    if (anchors.length >= 2) {
      if (at.distanceTo(anchors.first.point) <= near) return PenTap.close;
      if (at.distanceTo(anchors.last.point) <= near) return PenTap.finish;
    }
    anchors.add(Anchor(place));
    _placing = true;
    return PenTap.added;
  }

  /// 방금 놓은 점에서 [to]까지 끌어 손잡이를 만든다. [minPull]보다 짧으면 꺾인 점이다.
  void drag(Point<double> to, {required double minPull}) {
    if (!_placing) return;
    final p = anchors.last.point;
    final pull = to - p;
    anchors.last = pull.magnitude < minPull
        ? Anchor(p)
        : Anchor(p, handleIn: p - pull, handleOut: p + pull);
  }

  void up() => _placing = false;

  /// 두 손가락이 닿는 등으로 점을 놓다 말면 그 점을 뺀다.
  void cancelPlacing() {
    if (_placing) anchors.removeLast();
    _placing = false;
  }

  void removeLast() {
    if (anchors.isNotEmpty) anchors.removeLast();
    _placing = false;
  }

  bool canFinish({required bool closed}) => closed
      ? anchors.length >= 3 ||
            (anchors.length == 2 && anchors.any((a) => a.isSmooth))
      : anchors.length >= 2;

  void clear() {
    anchors.clear();
    _placing = false;
  }
}

/// 고치기 도구로 잡은 곳.
enum Grip { anchor, handleIn, handleOut, corner, body }

/// 고치기 도구로 선 하나를 끄는 동안의 상태. 손을 떼면 [anchors]를 저장한다.
class EditSession {
  EditSession._(this.line, this.grip, this.index, this._last, {this.pivot})
    : anchors = [...line.anchors];

  final SketchLine line;
  final Grip grip;

  /// 잡은 점의 번호. 몸통이면 -1.
  final int index;
  final List<Anchor> anchors;
  Point<double> _last;

  /// 귀퉁이로 키우거나 줄일 때 움직이지 않는 맞은편 귀퉁이.
  final Point<double>? pivot;

  /// 닫힌 모양을 고르면 둘레에 키우기·줄이기 귀퉁이를 보여 준다.
  static List<Point<double>> cornersOf(SketchLine line) {
    if (!line.closed) return const [];
    final b = anchorsBounds(line.anchors, closed: true);
    return [b.topLeft, b.topRight, b.bottomRight, b.bottomLeft];
  }

  /// 고른 선의 손잡이 → 점 → 아무 선의 몸통 순서로 잡는다.
  static EditSession? grab(
    Point<double> at, {
    required SketchLine? selected,
    required List<SketchLine> lines,
    required double near,
  }) {
    if (selected != null) {
      for (var i = 0; i < selected.anchors.length; i++) {
        final a = selected.anchors[i];
        if (a.handleOut case final h? when h.distanceTo(at) <= near) {
          return EditSession._(selected, Grip.handleOut, i, at);
        }
        if (a.handleIn case final h? when h.distanceTo(at) <= near) {
          return EditSession._(selected, Grip.handleIn, i, at);
        }
      }
      for (var i = 0; i < selected.anchors.length; i++) {
        if (selected.anchors[i].point.distanceTo(at) <= near) {
          return EditSession._(selected, Grip.anchor, i, at);
        }
      }
      final corners = cornersOf(selected);
      for (var i = 0; i < corners.length; i++) {
        if (corners[i].distanceTo(at) <= near) {
          return EditSession._(
            selected,
            Grip.corner,
            i,
            corners[i],
            pivot: corners[(i + 2) % 4],
          );
        }
      }
    }
    SketchLine? best;
    var bestDistance = near;
    for (final line in lines) {
      final distance = line.distanceTo(at);
      // 겹쳐 있으면 이미 고른 선을 먼저 잡는다.
      if (distance < bestDistance ||
          (distance <= near && line.id == selected?.id)) {
        best = line;
        bestDistance = distance;
      }
    }
    return best == null ? null : EditSession._(best, Grip.body, -1, at);
  }

  /// [snap]은 점을 옮길 때만 쓴다.
  void drag(Point<double> to, {Point<double> Function(Point<double>)? snap}) {
    switch (grip) {
      case Grip.body:
        final by = to - _last;
        for (var i = 0; i < anchors.length; i++) {
          anchors[i] = anchors[i].shifted(by);
        }
      case Grip.anchor:
        anchors[index] = anchors[index].movedTo(snap?.call(to) ?? to);
      case Grip.handleOut:
        final a = anchors[index];
        anchors[index] = Anchor(
          a.point,
          handleOut: to,
          // 둥근 점은 반대쪽 손잡이도 마주 보게 따라온다. 하트 끝처럼 꺾인 점은 그대로 둔다.
          handleIn: _mirrored(a) ? a.point * 2 - to : a.handleIn,
        );
      case Grip.handleIn:
        final a = anchors[index];
        anchors[index] = Anchor(
          a.point,
          handleIn: to,
          handleOut: _mirrored(a) ? a.point * 2 - to : a.handleOut,
        );
      case Grip.corner:
        _scale(to);
    }
    _last = to;
  }

  static bool _mirrored(Anchor a) {
    final i = a.handleIn, o = a.handleOut;
    if (i == null || o == null) return false;
    return (i + o - a.point * 2).magnitude <= 1e-6 * (1 + (o - i).magnitude);
  }

  /// 맞은편 귀퉁이를 붙잡고 비율을 지킨 채 키우거나 줄인다.
  void _scale(Point<double> to) {
    final pivot = this.pivot!;
    final corner = cornersOf(line)[index];
    final diagonal = corner - pivot;
    final length2 = diagonal.x * diagonal.x + diagonal.y * diagonal.y;
    if (length2 <= 1e-12) return;
    final drag = to - pivot;
    final s = max(0.05, (drag.x * diagonal.x + drag.y * diagonal.y) / length2);
    Point<double> map(Point<double> p) => pivot + (p - pivot) * s;
    for (var i = 0; i < anchors.length; i++) {
      final a = line.anchors[i];
      anchors[i] = Anchor(
        map(a.point),
        handleIn: a.handleIn == null ? null : map(a.handleIn!),
        handleOut: a.handleOut == null ? null : map(a.handleOut!),
      );
    }
  }
}
