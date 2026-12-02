import 'dart:convert';

enum NodeKind { concept, relation }

class GraphPoint {
  const GraphPoint(this.dx, this.dy);
  final double dx;
  final double dy;

  GraphPoint operator +(GraphPoint other) =>
      GraphPoint(dx + other.dx, dy + other.dy);
}

class GraphNode {
  const GraphNode({
    required this.id,
    required this.label,
    required this.kind,
    required this.position,
    this.type = '',
    this.referent,
  });

  final String id;
  final String label;
  final NodeKind kind;
  final GraphPoint position;
  final String type;
  final String? referent;

  bool get isGeneric => referent == null || referent == '*';

  GraphNode copyWith({
    String? label,
    GraphPoint? position,
    String? type,
    String? referent,
    bool clearReferent = false,
  }) {
    return GraphNode(
      id: id,
      label: label ?? this.label,
      kind: kind,
      position: position ?? this.position,
      type: type ?? this.type,
      referent: clearReferent ? null : referent ?? this.referent,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'label': label,
        'kind': kind.name,
        'x': position.dx,
        'y': position.dy,
        'type': type,
        'referent': referent,
      };

  factory GraphNode.fromJson(Map<String, Object?> json) => GraphNode(
        id: json['id']! as String,
        label: json['label']! as String,
        kind: NodeKind.values.byName(json['kind']! as String),
        position: GraphPoint(
          (json['x']! as num).toDouble(),
          (json['y']! as num).toDouble(),
        ),
        type: (json['type'] as String?) ?? '',
        referent: json['referent'] as String?,
      );
}

class GraphArc {
  const GraphArc({
    required this.id,
    required this.from,
    required this.to,
    required this.argument,
  });

  final String id;
  final String from;
  final String to;
  final int argument;

  GraphArc copyWith({String? from, String? to, int? argument}) => GraphArc(
        id: id,
        from: from ?? this.from,
        to: to ?? this.to,
        argument: argument ?? this.argument,
      );

  Map<String, Object> toJson() => {
        'id': id,
        'from': from,
        'to': to,
        'argument': argument,
      };

  factory GraphArc.fromJson(Map<String, Object?> json) => GraphArc(
        id: json['id']! as String,
        from: json['from']! as String,
        to: json['to']! as String,
        argument: json['argument']! as int,
      );
}

class ConceptGraph {
  const ConceptGraph({this.nodes = const [], this.arcs = const []});

  final List<GraphNode> nodes;
  final List<GraphArc> arcs;

  GraphNode node(String id) => nodes.firstWhere((item) => item.id == id);

  ConceptGraph copyWith({List<GraphNode>? nodes, List<GraphArc>? arcs}) =>
      ConceptGraph(nodes: nodes ?? this.nodes, arcs: arcs ?? this.arcs);

  String encode() => jsonEncode({
        'nodes': nodes.map((node) => node.toJson()).toList(),
        'arcs': arcs.map((arc) => arc.toJson()).toList(),
      });

  factory ConceptGraph.decode(String value) {
    final data = jsonDecode(value) as Map<String, Object?>;
    return ConceptGraph(
      nodes: (data['nodes']! as List)
          .map((item) => GraphNode.fromJson(item as Map<String, Object?>))
          .toList(),
      arcs: (data['arcs']! as List)
          .map((item) => GraphArc.fromJson(item as Map<String, Object?>))
          .toList(),
    );
  }
}
