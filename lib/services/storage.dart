import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../data/stitch_catalog.dart';
import '../geometry/bezier.dart';
import '../models/fabric.dart';
import '../models/placement.dart';
import '../models/project.dart';
import '../models/sketch_line.dart';
import '../models/stitch_choice.dart';

/// 기기에 저장해 둔 작품 하나.
class SavedProject {
  const SavedProject({
    required this.project,
    required this.updatedAt,
    this.lines = const [],
    this.fills = const {},
    this.plans = const {},
    this.stitches = const {},
  });

  final Project project;
  final DateTime updatedAt;
  final List<SketchLine> lines;
  final Map<String, Placement> fills;

  /// 배치안 A/B.
  final Map<String, Map<String, Placement>> plans;
  final Map<String, StitchChoice> stitches;

  Map<String, Object?> toJson() => {
    'version': 1,
    'project': {
      'id': project.id,
      'name': project.name,
      'kind': project.kind.name,
      'width': project.widthCm,
      'height': project.heightCm,
    },
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'lines': [for (final line in lines) _lineToJson(line)],
    'fills': _fillsToJson(fills),
    'plans': {
      for (final MapEntry(:key, :value) in plans.entries)
        key: _fillsToJson(value),
    },
    'stitches': {
      for (final MapEntry(:key, :value) in stitches.entries)
        key: {
          'style': value.style.name,
          'color': value.threadColor,
          'spacing': value.spacingMm,
        },
    },
  };

  static SavedProject fromJson(Map<String, Object?> json) {
    final p = json['project'] as Map<String, Object?>;
    return SavedProject(
      project: Project(
        id: p['id'] as String,
        name: p['name'] as String,
        kind: ProjectKind.values.byName(p['kind'] as String),
        widthCm: (p['width'] as num).toDouble(),
        heightCm: (p['height'] as num).toDouble(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int),
      lines: [
        for (final line in json['lines'] as List)
          _lineFromJson(line as Map<String, Object?>),
      ],
      fills: _fillsFromJson(json['fills'] as Map<String, Object?>),
      plans: {
        for (final MapEntry(:key, :value)
            in (json['plans'] as Map<String, Object?>).entries)
          key: _fillsFromJson(value as Map<String, Object?>),
      },
      stitches: {
        for (final MapEntry(:key, :value)
            in (json['stitches'] as Map<String, Object?>).entries)
          if (value case {
            'style': final String style,
            'color': final int color,
            'spacing': final num spacing,
          })
            if (StitchStyle.values.where((s) => s.name == style).firstOrNull
                case final known?)
              key: StitchChoice(
                style: known,
                threadColor: color,
                spacingMm: spacing.toDouble(),
              ),
      },
    );
  }
}

List<double>? _point(Point<double>? p) => p == null ? null : [p.x, p.y];

Point<double>? _pointFrom(Object? json) => json == null
    ? null
    : Point(((json as List)[0] as num).toDouble(), (json[1] as num).toDouble());

Map<String, Object?> _lineToJson(SketchLine line) => {
  'id': line.id,
  'closed': line.closed,
  'anchors': [
    for (final a in line.anchors)
      {
        'p': _point(a.point),
        if (a.handleIn != null) 'in': _point(a.handleIn),
        if (a.handleOut != null) 'out': _point(a.handleOut),
      },
  ],
};

SketchLine _lineFromJson(Map<String, Object?> json) => SketchLine(
  id: json['id'] as int,
  closed: json['closed'] as bool,
  anchors: [
    for (final a in json['anchors'] as List)
      Anchor(
        _pointFrom((a as Map)['p'])!,
        handleIn: _pointFrom(a['in']),
        handleOut: _pointFrom(a['out']),
      ),
  ],
);

Map<String, Object?> _fillsToJson(Map<String, Placement> fills) => {
  for (final MapEntry(:key, :value) in fills.entries)
    key: {
      'fabric': value.fabricId,
      'x': value.offset.x,
      'y': value.offset.y,
      'scale': value.scale,
      'rotation': value.rotation,
    },
};

Map<String, Placement> _fillsFromJson(Map<String, Object?> json) => {
  for (final MapEntry(:key, :value) in json.entries)
    if (value case {
      'fabric': final String fabric,
      'x': final num x,
      'y': final num y,
      'scale': final num scale,
      'rotation': final num rotation,
    })
      key: Placement(
        fabricId: fabric,
        offset: Point(x.toDouble(), y.toDouble()),
        scale: scale.toDouble(),
        rotation: rotation.toDouble(),
      ),
};

Map<String, Object?> fabricToJson(Fabric fabric) => {
  'id': fabric.id,
  'name': fabric.name,
  'pattern': fabric.pattern.name,
  'base': fabric.base,
  'ink': fabric.ink,
  'photoWidthCm': fabric.photoWidthCm,
};

Fabric fabricFromJson(Map<String, Object?> json, Uint8List? photo) => Fabric(
  id: json['id'] as String,
  name: json['name'] as String,
  pattern: FabricPattern.values.byName(json['pattern'] as String),
  base: json['base'] as int,
  ink: json['ink'] as int,
  photo: photo,
  photoWidthCm: (json['photoWidthCm'] as num?)?.toDouble(),
);

/// 작품과 내가 넣은 천을 기기에 넣어 두는 곳.
abstract class ProjectStore {
  /// 최근에 고친 작품부터.
  List<SavedProject> projects();

  /// 저장한 작품 수(작품을 읽지 않고 센다).
  int get count;
  void save(SavedProject project);
  void delete(String id);

  /// 내가 넣은 천(최근 것부터).
  List<Fabric> fabrics();
  void saveFabric(Fabric fabric);
  void deleteFabric(String id);
}

/// 앱을 끄면 사라지는 저장소. 테스트와, 기기 저장소를 열지 못했을 때 쓴다.
class MemoryProjectStore implements ProjectStore {
  final _projects = <String, String>{};
  final _fabrics = <String, ({String json, Uint8List? photo})>{};

  @override
  List<SavedProject> projects() => _sorted(_projects.values);

  @override
  int get count => _projects.length;

  @override
  void save(SavedProject project) =>
      _projects[project.project.id] = jsonEncode(project.toJson());

  @override
  void delete(String id) => _projects.remove(id);

  @override
  List<Fabric> fabrics() => [
    for (final f in _fabrics.values.toList().reversed)
      fabricFromJson(jsonDecode(f.json) as Map<String, Object?>, f.photo),
  ];

  @override
  void saveFabric(Fabric fabric) => _fabrics[fabric.id] = (
    json: jsonEncode(fabricToJson(fabric)),
    photo: fabric.photo,
  );

  @override
  void deleteFabric(String id) => _fabrics.remove(id);
}

/// Hive 상자에 넣어 두는 저장소. 작품은 JSON 글, 천 사진은 바이트 그대로.
class HiveProjectStore implements ProjectStore {
  HiveProjectStore(this._projects, this._fabrics, this._photos);

  static Future<HiveProjectStore> open() async => HiveProjectStore(
    await Hive.openBox<String>('projects'),
    await Hive.openBox<String>('fabrics'),
    await Hive.openBox<Uint8List>('fabric_photos'),
  );

  final Box<String> _projects;
  final Box<String> _fabrics;
  final Box<Uint8List> _photos;

  @override
  List<SavedProject> projects() => _sorted(_projects.values);

  @override
  int get count => _projects.length;

  @override
  void save(SavedProject project) =>
      _projects.put(project.project.id, jsonEncode(project.toJson()));

  @override
  void delete(String id) => _projects.delete(id);

  @override
  List<Fabric> fabrics() {
    final result = <Fabric>[];
    for (final key in _fabrics.keys) {
      try {
        result.add(
          fabricFromJson(
            jsonDecode(_fabrics.get(key)!) as Map<String, Object?>,
            _photos.get(key),
          ),
        );
      } on Object {
        // 망가진 천 하나 때문에 서랍 전체를 못 열면 안 된다.
      }
    }
    return result.reversed.toList();
  }

  @override
  void saveFabric(Fabric fabric) {
    _fabrics.put(fabric.id, jsonEncode(fabricToJson(fabric)));
    if (fabric.photo case final photo?) _photos.put(fabric.id, photo);
  }

  @override
  void deleteFabric(String id) {
    _fabrics.delete(id);
    _photos.delete(id);
  }
}

List<SavedProject> _sorted(Iterable<String> values) {
  final result = <SavedProject>[];
  for (final value in values) {
    try {
      result.add(
        SavedProject.fromJson(jsonDecode(value) as Map<String, Object?>),
      );
    } on Object {
      // 읽지 못하는 작품은 건너뛴다.
    }
  }
  return result..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
}

/// 앱을 시작할 때 기기 저장소로 바꿔 끼운다(main.dart).
final projectStoreProvider = Provider<ProjectStore>(
  (ref) => MemoryProjectStore(),
);

/// 저장소가 바뀔 때마다 하나씩 올라간다. 작품 목록을 다시 읽을 때 쓴다.
final storeVersionProvider = NotifierProvider<StoreVersion, int>(
  StoreVersion.new,
);

class StoreVersion extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
