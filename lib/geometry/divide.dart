import 'dart:math';

import 'segment.dart';

typedef Division = ({int columns, int rows});

/// 한 칸이 정사각형으로 딱 떨어지는 나누기들. 큰 칸부터.
List<Division> squareDivisions(
  double width,
  double height, {
  int maxCount = 30,
}) => [
  for (var columns = 1; columns <= maxCount; columns++)
    if (height * columns / width case final rows
        when (rows - rows.round()).abs() < 1e-6 &&
            rows.round() >= 1 &&
            rows.round() <= maxCount &&
            columns * rows.round() > 1)
      (columns: columns, rows: rows.round()),
];

/// 틀을 [division]대로 똑같이 나누는 선들.
List<Segment> divisionLines(double width, double height, Division division) => [
  for (var i = 1; i < division.columns; i++)
    Segment(
      Point(width * i / division.columns, 0),
      Point(width * i / division.columns, height),
    ),
  for (var j = 1; j < division.rows; j++)
    Segment(
      Point(0, height * j / division.rows),
      Point(width, height * j / division.rows),
    ),
];
