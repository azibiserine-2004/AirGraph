import 'package:airgraph_engine/airgraph_engine.dart';

GraphNode concept(
  String id,
  String type, {
  String? referent = '*',
  double x = 100,
  double y = 100,
}) =>
    GraphNode(
      id: id,
      label: type,
      kind: NodeKind.concept,
      type: type,
      referent: referent,
      position: GraphPoint(x, y),
    );

GraphNode relation(String id, String label, {double x = 300, double y = 160}) =>
    GraphNode(
      id: id,
      label: label,
      kind: NodeKind.relation,
      position: GraphPoint(x, y),
    );

ConceptGraph transportGraph({
  String planeType = 'Avion',
  String? planeReferent = '*',
  String relationName = 'Transporte',
  bool swapArguments = false,
}) {
  const passengerId = 'passenger';
  const planeId = 'plane';
  const relationId = 'transport';
  return ConceptGraph(
    nodes: [
      concept(passengerId, 'Passager', referent: 'Alice'),
      concept(planeId, planeType, referent: planeReferent),
      relation(relationId, relationName),
    ],
    arcs: [
      GraphArc(
        id: 'arg1',
        from: relationId,
        to: swapArguments ? planeId : passengerId,
        argument: 1,
      ),
      GraphArc(
        id: 'arg2',
        from: relationId,
        to: swapArguments ? passengerId : planeId,
        argument: 2,
      ),
    ],
  );
}
