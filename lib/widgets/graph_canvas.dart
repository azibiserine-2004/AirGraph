import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../domain.dart';

import 'package:airgraph_engine/airgraph_engine.dart';

class GraphCanvas extends StatelessWidget {
  const GraphCanvas({
    required this.graph,
    this.onNodeMoved,
    this.onNodeMoveStart,
    this.onNodeMoveEnd,
    this.onNodeTap,
    this.highlightedNodes = const {},
    this.highlightedArcs = const {},
    this.height = 430,
    super.key,
  });

  final ConceptGraph graph;
  final ValueChanged<GraphNode>? onNodeMoved;
  final ValueChanged<GraphNode>? onNodeMoveStart;
  final VoidCallback? onNodeMoveEnd;
  final ValueChanged<GraphNode>? onNodeTap;
  final Set<String> highlightedNodes;
  final Set<String> highlightedArcs;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFFBFCFE),
          border: Border.all(color: AirColors.border),
          borderRadius: BorderRadius.circular(9),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaleX = constraints.maxWidth / 620;
            final scaleY = height / 430;
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GraphPainter(
                      graph,
                      highlightedArcs,
                      highlightedNodes,
                    ),
                  ),
                ),
                if (graph.nodes.isEmpty)
                  const Center(
                    child: Text(
                      'Ajoutez un concept ou une relation pour commencer.',
                      style: TextStyle(color: AirColors.muted),
                    ),
                  ),
                for (final node in graph.nodes)
                  Positioned(
                    left: node.position.dx * scaleX - 72 * scaleX.clamp(.55, 1),
                    top: node.position.dy * scaleY - 32,
                    child: GestureDetector(
                      onTap: () => onNodeTap?.call(node),
                      onPanStart: onNodeMoved == null
                          ? null
                          : (_) => onNodeMoveStart?.call(node),
                      onPanEnd: onNodeMoved == null
                          ? null
                          : (_) => onNodeMoveEnd?.call(),
                      onPanUpdate: onNodeMoved == null
                          ? null
                          : (details) => onNodeMoved!(
                                node.copyWith(
                                  position: GraphPoint(
                                    (node.position.dx +
                                            details.delta.dx / scaleX)
                                        .clamp(75, 545)
                                        .toDouble(),
                                    (node.position.dy +
                                            details.delta.dy / scaleY)
                                        .clamp(30, 400)
                                        .toDouble(),
                                  ),
                                ),
                              ),
                      child: _NodeChip(
                        node: node,
                        highlighted: highlightedNodes.contains(node.id),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

class _NodeChip extends StatelessWidget {
  const _NodeChip({
    required this.node,
    required this.highlighted,
  });
  final GraphNode node;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Container(
        width: 144,
        height: 60,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: highlighted
              ? const Color(0xFFEAF9F1)
              : node.kind == NodeKind.concept
                  ? Colors.white
                  : const Color(0xFFE9F9FB),
          borderRadius: BorderRadius.circular(
            node.kind == NodeKind.concept ? 9 : 28,
          ),
          border: Border.all(
            color: highlighted
                ? AirColors.success
                : node.kind == NodeKind.concept
                    ? const Color(0xFF87ACE8)
                    : const Color(0xFF72CDDB),
            width: highlighted ? 2 : 1.3,
          ),
          boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8)],
        ),
        child: Tooltip(
          message: node.kind == NodeKind.concept
              ? '${node.type} : ${node.referent ?? '*'}'
              : node.label,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                node.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AirColors.navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (node.kind == NodeKind.concept)
                Text(
                  '${node.type} : ${node.referent ?? '*'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AirColors.muted,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      );
}

class _GraphPainter extends CustomPainter {
  _GraphPainter(this.graph, this.highlightedArcs, this.highlightedNodes);

  final ConceptGraph graph;
  final Set<String> highlightedArcs;
  final Set<String> highlightedNodes;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 620;
    final scaleY = size.height / 430;
    final dot = Paint()..color = const Color(0xFFE5EBF3);
    for (double x = 12; x < size.width; x += 18) {
      for (double y = 12; y < size.height; y += 18) {
        canvas.drawCircle(Offset(x, y), .75, dot);
      }
    }

    for (final arc in graph.arcs) {
      final relationItems = graph.nodes.where((node) => node.id == arc.from);
      final conceptItems = graph.nodes.where((node) => node.id == arc.to);
      if (relationItems.isEmpty || conceptItems.isEmpty) continue;
      final relation = relationItems.first;
      final concept = conceptItems.first;

      // Convention des graphes conceptuels : les arguments 1 .. n-1 entrent
      // dans la relation (concept -> relation), le dernier en sort
      // (relation -> concept). Ex. : [Passager] -> (Réserve) -> [Billet].
      final arity = AviationDomain.arityOf(relation.label) ??
          graph.arcs
              .where((item) => item.from == relation.id)
              .map((item) => item.argument)
              .fold<int>(2, math.max);
      final intoRelation = arc.argument < arity;
      final source = intoRelation ? concept : relation;
      final target = intoRelation ? relation : concept;

      final sourceCenter = Offset(
        source.position.dx * scaleX,
        source.position.dy * scaleY,
      );
      final targetCenter = Offset(
        target.position.dx * scaleX,
        target.position.dy * scaleY,
      );
      final delta = targetCenter - sourceCenter;
      final distance = delta.distance;
      if (distance < 1) continue;
      final direction = delta / distance;

      // On part du bord du rectangle de la source et on arrive au bord du
      // rectangle de la cible (et non plus à une distance fixe du centre).
      final reach = _boxReach(
        direction,
        3,
        scaleX,
        scaleY,
      );
      final actualStart = sourceCenter + direction * reach;
      final actualEnd = targetCenter - direction * reach;
      final visible = distance - 2 * reach;
      if (visible < 8) continue; // noeuds trop proches : pas de place

      final highlighted = highlightedArcs.contains(arc.id);
      final paint = Paint()
        ..color = highlighted ? AirColors.success : AirColors.cyan
        ..strokeWidth = highlighted ? 3 : 1.7
        ..style = PaintingStyle.stroke;
      canvas.drawLine(actualStart, actualEnd, paint);
      final angle = math.atan2(direction.dy, direction.dx);
      final arrow = Path()
        ..moveTo(actualEnd.dx, actualEnd.dy)
        ..lineTo(
          actualEnd.dx - 11 * math.cos(angle - .45),
          actualEnd.dy - 11 * math.sin(angle - .45),
        )
        ..lineTo(
          actualEnd.dx - 11 * math.cos(angle + .45),
          actualEnd.dy - 11 * math.sin(angle + .45),
        )
        ..close();
      canvas.drawPath(arrow, paint..style = PaintingStyle.fill);
      final middle = Offset.lerp(actualStart, actualEnd, .5)!;
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${arc.argument}',
          style: TextStyle(
            color: highlighted ? AirColors.success : const Color(0xFF27889D),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.drawCircle(middle, 11, Paint()..color = Colors.white);
      textPainter.paint(
        canvas,
        middle - Offset(textPainter.width / 2, textPainter.height / 2),
      );
    }
  }

  /// Distance entre le centre d'un noeud (rectangle 144 x 60) et son bord,
  /// dans la direction donnée.
  static double _boxReach(
    Offset direction,
    double padding,
    double scaleX,
    double scaleY,
  ) {
    final halfWidth = (72 + padding) * scaleX.clamp(.55, 1);
    final halfHeight = (32 + padding) * scaleY.clamp(.75, 1);
    final tx = direction.dx.abs() < 1e-6
        ? double.infinity
        : halfWidth / direction.dx.abs();
    final ty = direction.dy.abs() < 1e-6
        ? double.infinity
        : halfHeight / direction.dy.abs();
    return math.min(tx, ty);
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) =>
      oldDelegate.graph != graph ||
      oldDelegate.highlightedArcs != highlightedArcs ||
      oldDelegate.highlightedNodes != highlightedNodes;
}
