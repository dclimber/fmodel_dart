/// Publishes actions downstream.
///
/// - `A`: action type
/// - `ARM`: action-result metadata type
/// - `AM`: action metadata type
abstract interface class ActionPublisher<A, ARM, AM> {
  /// Publishes [actions].
  Stream<A> publish(Stream<A> actions);

  /// Publishes [actions] paired with action-result metadata.
  Stream<(A, AM)> publishWithMetaData(Stream<(A, ARM)> actions);
}

typedef PublishActions<A> = Stream<A> Function(Stream<A> actions);
typedef PublishActionsWithMetaData<A, ARM, AM> =
    Stream<(A, AM)> Function(Stream<(A, ARM)> actions);

final class _ActionPublisher<A, ARM, AM>
    implements ActionPublisher<A, ARM, AM> {
  _ActionPublisher({
    required PublishActions<A> publish,
    required PublishActionsWithMetaData<A, ARM, AM> publishWithMetaData,
  }) : _publish = publish,
       _publishWithMetaData = publishWithMetaData;

  final PublishActions<A> _publish;
  final PublishActionsWithMetaData<A, ARM, AM> _publishWithMetaData;

  @override
  Stream<A> publish(Stream<A> actions) => _publish(actions);

  @override
  Stream<(A, AM)> publishWithMetaData(Stream<(A, ARM)> actions) =>
      _publishWithMetaData(actions);
}

/// Action publisher constructor-like function.
ActionPublisher<A, ARM, AM> createActionPublisher<A, ARM, AM>({
  required PublishActions<A> publish,
  required PublishActionsWithMetaData<A, ARM, AM> publishWithMetaData,
}) {
  return _ActionPublisher(
    publish: publish,
    publishWithMetaData: publishWithMetaData,
  );
}
