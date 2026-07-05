/// Publishes actions produced by a saga manager.
///
/// - `A`: action type
/// - `ARM`: action-result metadata type
/// - `AM`: action metadata type
abstract interface class ActionPublisher<A, ARM, AM> {
  /// Publishes [actions].
  Stream<A> publish(Stream<A> actions);

  /// Publishes [actions] paired with action-result metadata.
  Stream<(A, AM)> publishWithMetadata(Stream<(A, ARM)> actions);
}

/// Function that publishes actions without metadata.
typedef PublishActions<A> = Stream<A> Function(Stream<A> actions);

/// Function that publishes actions and maps result metadata to action metadata.
typedef PublishActionsWithMetadata<A, ARM, AM> =
    Stream<(A, AM)> Function(Stream<(A, ARM)> actions);

final class _ActionPublisher<A, ARM, AM>
    implements ActionPublisher<A, ARM, AM> {
  _ActionPublisher({
    required PublishActions<A> publish,
    required PublishActionsWithMetadata<A, ARM, AM> publishWithMetadata,
  }) : _publish = publish,
       _publishWithMetadata = publishWithMetadata;

  final PublishActions<A> _publish;
  final PublishActionsWithMetadata<A, ARM, AM> _publishWithMetadata;

  @override
  Stream<A> publish(Stream<A> actions) => _publish(actions);

  @override
  Stream<(A, AM)> publishWithMetadata(Stream<(A, ARM)> actions) =>
      _publishWithMetadata(actions);
}

/// Creates an [ActionPublisher] from publish functions.
ActionPublisher<A, ARM, AM> createActionPublisher<A, ARM, AM>({
  required PublishActions<A> publish,
  required PublishActionsWithMetadata<A, ARM, AM> publishWithMetadata,
}) {
  return _ActionPublisher(
    publish: publish,
    publishWithMetadata: publishWithMetadata,
  );
}
