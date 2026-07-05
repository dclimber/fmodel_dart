import 'action_publisher.dart';
import '../domain/function_types.dart';
import '../domain/saga.dart';

/// Coordinates saga reactions and action publishing.
///
/// A saga manager computes actions from action results, then delegates
/// publishing to an [ActionPublisher]. Metadata-aware methods preserve metadata
/// across that boundary.
///
/// - `AR`: action result type
/// - `A`: action type
/// - `ARM`: action-result metadata type
/// - `AM`: action metadata type
abstract interface class SagaManager<AR, A, ARM, AM>
    implements SagaContract<AR, A>, ActionPublisher<A, ARM, AM> {
  /// Computes actions for [actionResult] without publishing them.
  Stream<A> computeNewActions(AR actionResult);

  /// Computes and publishes actions for [actionResult].
  Stream<A> handle(AR actionResult);

  /// Computes and publishes actions for [actionResult] with [metadata].
  Stream<(A, AM)> handleWithMetadata(AR actionResult, ARM metadata);

  /// Computes and publishes actions for all [actionResults].
  Stream<A> handleAll(Stream<AR> actionResults);

  /// Computes and publishes actions for all metadata-bearing [actionResults].
  Stream<(A, AM)> handleAllWithMetadata(Stream<(AR, ARM)> actionResults);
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
  Stream<(A, AM)> publishWithMetadata(Stream<(A, ARM)> actions) =>
      _actionPublisher.publishWithMetadata(actions);

  @override
  Stream<A> computeNewActions(AR actionResult) => react(actionResult);

  @override
  Stream<A> handle(AR actionResult) => publish(computeNewActions(actionResult));

  @override
  Stream<(A, AM)> handleWithMetadata(AR actionResult, ARM metadata) {
    final actionsWithMetadata = computeNewActions(
      actionResult,
    ).map((action) => (action, metadata));
    return publishWithMetadata(actionsWithMetadata);
  }

  @override
  Stream<A> handleAll(Stream<AR> actionResults) =>
      actionResults.asyncExpand(handle);

  @override
  Stream<(A, AM)> handleAllWithMetadata(Stream<(AR, ARM)> actionResults) =>
      actionResults.asyncExpand(
        (actionResultAndMetadata) => handleWithMetadata(
          actionResultAndMetadata.$1,
          actionResultAndMetadata.$2,
        ),
      );
}

/// Creates a [SagaManager] from a [saga] and [actionPublisher].
SagaManager<AR, A, ARM, AM> createSagaManager<AR, A, ARM, AM>({
  required SagaContract<AR, A> saga,
  required ActionPublisher<A, ARM, AM> actionPublisher,
}) {
  return _SagaManager(saga: saga, actionPublisher: actionPublisher);
}
