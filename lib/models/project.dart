/// 만들 수 있는 작품 종류와 기본 크기(cm). 자유 크기는 기본 크기가 없다.
enum ProjectKind {
  wallet('지갑', '주머니에 쏙 들어가요', 20, 10),
  pouch('파우치', '작은 보물을 담아요', 22, 15),
  cushion('쿠션 커버', '소파가 포근해져요', 45, 45),
  tablecloth('식탁보', '밥상이 화사해져요', 120, 80),
  blanket('이불', '조각조각 덮고 자요', 150, 200),
  custom('자유 크기', '마음대로 정해 봐요', null, null);

  const ProjectKind(this.label, this.tagline, this.widthCm, this.heightCm);

  final String label;
  final String tagline;
  final double? widthCm;
  final double? heightCm;

  String get defaultName =>
      this == ProjectKind.custom ? '나의 패치워크' : '나의 $label';

  String get sizeLabel {
    final width = widthCm, height = heightCm;
    return width == null || height == null
        ? '내 맘대로'
        : formatSize(width, height);
  }
}

class Project {
  const Project({
    required this.name,
    required this.kind,
    required this.widthCm,
    required this.heightCm,
    this.id = '',
  });

  /// 기기에 저장할 때 쓰는 이름표. 시작할 때 정해진다.
  final String id;

  Project withId(String id) => Project(
    id: id,
    name: name,
    kind: kind,
    widthCm: widthCm,
    heightCm: heightCm,
  );

  static const minCm = 1.0;
  static const maxCm = 300.0;

  final String name;
  final ProjectKind kind;
  final double widthCm;
  final double heightCm;

  String get sizeLabel => formatSize(widthCm, heightCm);
}

/// 소수 한 자리까지 반올림해서 45.0은 '45', 10.5는 '10.5'로 적는다.
String formatCm(double cm) {
  final rounded = (cm * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
}

String formatSize(double width, double height) =>
    '${formatCm(width)} × ${formatCm(height)}cm';
