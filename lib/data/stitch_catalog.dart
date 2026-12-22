/// 바느질은 두 가지로 나눈다.
enum StitchGroup {
  /// 조각끼리 잇는 방법. 겉에서는 거의 보이지 않는다.
  seam('이음선 방식', '조각끼리 잇는 방법이에요. 겉에서는 거의 안 보여요.'),

  /// 겉에 보이게 넣는 바느질.
  decorative('겉 장식 스티치', '겉에 보이게 넣어서 꾸미는 바느질이에요.');

  const StitchGroup(this.label, this.summary);

  final String label;
  final String summary;
}

/// 바느질 종류.
enum StitchStyle {
  handPiecing,
  machineStraight,
  ladder,
  running,
  backstitch,
  whip,
  blanket,
  feather,
  herringbone,
  chain,
  sashiko,
  machineZigzag;

  StitchInfo get info => stitchCatalog[this]!;
}

/// 바느질 한 종류를 처음 배우는 사람에게 알려 주는 정보.
class StitchInfo {
  const StitchInfo({
    required this.nameKo,
    required this.nameEn,
    required this.summary,
    required this.usedFor,
    required this.difficulty,
    required this.group,
    required this.threadWidthMm,
    required this.spacingMm,
  });

  final String nameKo;
  final String nameEn;

  /// 한 줄 설명.
  final String summary;

  /// 주로 쓰는 곳.
  final String usedFor;

  /// ★ 1~3.
  final int difficulty;
  final StitchGroup group;

  /// 기본 실 굵기(mm).
  final double threadWidthMm;

  /// 기본 땀 간격(mm): 무늬 하나가 되풀이되는 길이.
  final double spacingMm;

  /// 겉에서 보이는 바느질인지.
  bool get visibleOutside => group == StitchGroup.decorative;

  String get stars => '★' * difficulty + '☆' * (3 - difficulty);
}

const stitchCatalog = <StitchStyle, StitchInfo>{
  StitchStyle.handPiecing: StitchInfo(
    nameKo: '손 홈질',
    nameEn: 'Hand piecing',
    summary: '두 조각을 겉끼리 맞대고, 바늘을 위아래로 촘촘히 떠서 잇는 가장 기본 바느질이에요.',
    usedFor: '손바느질 퀼트의 조각 잇기',
    difficulty: 1,
    group: StitchGroup.seam,
    threadWidthMm: 0.4,
    spacingMm: 3,
  ),
  StitchStyle.machineStraight: StitchInfo(
    nameKo: '재봉틀 직선',
    nameEn: 'Machine straight stitch',
    summary: '재봉틀로 곧게 박는 바느질이에요. 빠르고 튼튼하게 이을 수 있어요.',
    usedFor: '큰 이불·식탁보의 조각 잇기',
    difficulty: 1,
    group: StitchGroup.seam,
    threadWidthMm: 0.3,
    spacingMm: 2.5,
  ),
  StitchStyle.ladder: StitchInfo(
    nameKo: '공그르기',
    nameEn: 'Ladder stitch',
    summary: '두 천의 접힌 끝을 사다리처럼 번갈아 떠서, 실이 겉으로 안 보이게 잇는 바느질이에요.',
    usedFor: '창구멍 막기, 아플리케 붙이기',
    difficulty: 2,
    group: StitchGroup.seam,
    threadWidthMm: 0.3,
    spacingMm: 4,
  ),
  StitchStyle.running: StitchInfo(
    nameKo: '홈질(러닝)',
    nameEn: 'Running stitch',
    summary: '바늘을 일정하게 위아래로 떠서 점선처럼 보이게 하는 바느질이에요.',
    usedFor: '퀼팅 선, 테두리 장식',
    difficulty: 1,
    group: StitchGroup.decorative,
    threadWidthMm: 0.8,
    spacingMm: 5,
  ),
  StitchStyle.backstitch: StitchInfo(
    nameKo: '박음질',
    nameEn: 'Backstitch',
    summary: '한 땀 뒤로 돌아가 떠서, 짧은 선이 빈틈없이 이어지게 하는 바느질이에요.',
    usedFor: '글씨·윤곽선 수놓기, 튼튼한 손바느질',
    difficulty: 1,
    group: StitchGroup.decorative,
    threadWidthMm: 0.8,
    spacingMm: 3,
  ),
  StitchStyle.whip: StitchInfo(
    nameKo: '감침질',
    nameEn: 'Whipstitch',
    summary: '천 가장자리를 비스듬히 감아 넘기는 바느질이에요. 올이 풀리지 않게 막아 줘요.',
    usedFor: '부직포 가장자리, 아플리케 테두리',
    difficulty: 1,
    group: StitchGroup.decorative,
    threadWidthMm: 0.8,
    spacingMm: 4,
  ),
  StitchStyle.blanket: StitchInfo(
    nameKo: '블랭킷',
    nameEn: 'Blanket stitch',
    summary: '가장자리를 따라 실이 달리고, 안쪽으로 빗살이 꽂히는 바느질이에요.',
    usedFor: '담요·부직포 테두리, 아플리케',
    difficulty: 2,
    group: StitchGroup.decorative,
    threadWidthMm: 0.9,
    spacingMm: 5,
  ),
  StitchStyle.feather: StitchInfo(
    nameKo: '페더',
    nameEn: 'Feather stitch',
    summary: '깃털처럼 V자가 좌우로 번갈아 갈라지는 바느질이에요.',
    usedFor: '크레이지 퀼트 이음선 장식',
    difficulty: 3,
    group: StitchGroup.decorative,
    threadWidthMm: 0.8,
    spacingMm: 6,
  ),
  StitchStyle.herringbone: StitchInfo(
    nameKo: '헤링본',
    nameEn: 'Herringbone stitch',
    summary: '실이 X자로 엇갈리며 나아가는 바느질이에요.',
    usedFor: '이음선 위 장식, 단 고정',
    difficulty: 2,
    group: StitchGroup.decorative,
    threadWidthMm: 0.8,
    spacingMm: 6,
  ),
  StitchStyle.chain: StitchInfo(
    nameKo: '체인',
    nameEn: 'Chain stitch',
    summary: '작은 고리를 사슬처럼 이어 가는 바느질이에요.',
    usedFor: '굵은 윤곽선, 줄기·덩굴 수놓기',
    difficulty: 2,
    group: StitchGroup.decorative,
    threadWidthMm: 0.9,
    spacingMm: 4,
  ),
  StitchStyle.sashiko: StitchInfo(
    nameKo: '사시코',
    nameEn: 'Sashiko',
    summary: '굵은 실로 길고 고르게 뜨는 일본식 홈질이에요.',
    usedFor: '천을 덧대 튼튼하게, 기하학 무늬',
    difficulty: 2,
    group: StitchGroup.decorative,
    threadWidthMm: 1.3,
    spacingMm: 7,
  ),
  StitchStyle.machineZigzag: StitchInfo(
    nameKo: '재봉틀 지그재그',
    nameEn: 'Machine zigzag',
    summary: '재봉틀로 바늘이 좌우로 오가며 박는 바느질이에요.',
    usedFor: '아플리케 가장자리, 올 풀림 막기',
    difficulty: 1,
    group: StitchGroup.decorative,
    threadWidthMm: 0.4,
    spacingMm: 2,
  ),
};
