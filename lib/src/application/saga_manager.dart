import 'action_publisher.dart';
import '../domain/function_types.dart';
import '../domain/saga.dart';

/// Stateless process orchestrator.
///
/// It reacts on action results of type `AR` and produces new actions `A`,
/// optionally propagating metadata through the publishing boundary.
///
/// - `AR`: action result type
/// - `A`: action type
/// - `ARM`: action-result metadata type
/// - `AM`: action metadata type
abstract interface class SagaManager<AR, A, ARM, AM>
    implements SagaContract<AR, A>, ActionPublisher<A, ARM, AM> {
  /// Computes new actions for [actionResult].
  Stream<A> computeNewActions(AR actionResult);

  /// Computes and publishes actions for [actionResult].
  Stream<A> handle(AR actionResult);

  /// Computes and publishes actions for [actionResult] with [metaData].
  Stream<(A, AM)> handleWithMetaData(AR actionResult, ARM metaData);

  /// Computes and publishes actions for all [actionResults].
  Stream<A> handleAll(Stream<AR> actionResults);

  /// Computes and publishes actions for all [actionResults] with metadata.
  Stream<(A, AM)> handleAllWithMetaData(Stream<(AR, ARM)> actionResults);
}

final class _SagaManager<AR, A, ARM, AM>
    implements SagaManager<AR, A, ARM, AM> {
  _SagaManager({
    required SagaContract<AR, A> saga,
    required ActionPublisher<A, ARM, AM> actionPublisher,
  }) : _saga = saga,
       _actionPublisher = actionPublisher;

  final SagaContract<AR, A> _saga;
  final ActionPublisher<A, ARM, AM> _actionPublisher;

  @override
  React<AR, A> get react => _saga.react;

  @override
  Stream<A> publish(Stream<A> actions) => _actionPublisher.publish(actions);

  @override
  Stream<(A, AM)> publishWithMetaData(Stream<(A, ARM)> actions) =>
      _actionPublisher.publishWithMetaData(actions);

  @override
  Stream<A> computeNewActions(AR actionResult) => react(actionResult);

  @override
  Stream<A> handle(AR actionResult) => publish(computeNewActions(actionResult));

  @override
  Stream<(A, AM)> handleWithMetaData(AR actionResult, ARM metaData) {
    final actionsWithMetaData = computeNewActions(
      actionResult,
    ).map((action) => (action, metaData));
    return publishWithMetaData(actionsWithMetaData);
  }

  @override
  Stream<A> handleAll(Stream<AR> actionResults) =>
      actionResults.asyncExpand(handle);

  @override
  Stream<(A, AM)> handleAllWithMetaData(Stream<(AR, ARM)> actionResults) =>
      actionResults.asyncExpand(
        (actionResultAndMetaData) => handleWithMetaData(
          actionResultAndMetaData.$1,
          actionResultAndMetaData.$2,
        ),
      );
}

/// Saga manager constructor-like function.
SagaManager<AR, A, ARM, AM> createSagaManager<AR, A, ARM, AM>({
  required SagaContract<AR, A> saga,
  required ActionPublisher<A, ARM, AM> actionPublisher,
}) {
  return _SagaManager(saga: saga, actionPublisher: actionPublisher);
}
