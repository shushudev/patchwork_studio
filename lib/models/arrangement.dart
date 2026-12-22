import 'dart:math';

/// 배치안을 담아 두는 칸.
const arrangementSlots = ['A', 'B'];

/// 조각마다 천을 하나씩 섞어 고른다.
///
/// 맞닿은 조각([neighbors])에는 될 수 있으면 다른 천을 놓고, 천은 고르게 돌려 쓴다.
/// 이웃에 이미 놓인 천 가짓수가 가장 많은 조각부터 채워서(DSatur) 겹침을 줄이고,
/// 같으면 이웃이 많은 조각, 그래도 같으면 [random]으로 고른다.
Map<String, String> shuffleFabrics({
  required List<String> pieceKeys,
  required List<String> fabricIds,
  required Map<String, Set<String>> neighbors,
  required Random random,
}) {
  if (fabricIds.isEmpty) return const {};
  final left = [...pieceKeys]..shuffle(random);
  final used = {for (final id in fabricIds) id: 0};
  final result = <String, String>{};
  Set<String> takenBy(String piece) => {
    for (final other in neighbors[piece] ?? const <String>{})
      if (result[other] case final id?) id,
  };
  while (left.isNotEmpty) {
    var best = 0;
    for (var i = 1; i < left.length; i++) {
      final a = takenBy(left[i]).length, b = takenBy(left[best]).length;
      if (a > b ||
          (a == b &&
              (neighbors[left[i]]?.length ?? 0) >
                  (neighbors[left[best]]?.length ?? 0))) {
        best = i;
      }
    }
    final piece = left.removeAt(best);
    final taken = takenBy(piece);
    var candidates = [
      for (final id in fabricIds)
        if (!taken.contains(id)) id,
    ];
    if (candidates.isEmpty) candidates = [...fabricIds];
    // 덜 쓴 천을 먼저, 같으면 무작위로.
    final fewest = candidates.map((id) => used[id]!).reduce(min);
    final pool = [
      for (final id in candidates)
        if (used[id] == fewest) id,
    ];
    final pick = pool[random.nextInt(pool.length)];
    result[piece] = pick;
    used[pick] = used[pick]! + 1;
  }
  return result;
}

/// 이음선으로 맞닿은 조각끼리 이웃으로 묶는다.
Map<String, Set<String>> neighborsFrom(Iterable<List<String>> seams) {
  final result = <String, Set<String>>{};
  for (final pair in seams) {
    if (pair.length < 2) continue;
    result.putIfAbsent(pair[0], () => {}).add(pair[1]);
    result.putIfAbsent(pair[1], () => {}).add(pair[0]);
  }
  return result;
}
