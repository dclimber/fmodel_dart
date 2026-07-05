import 'function_types.dart';
import 'view_state_repository.dart';
import '../domain/function_types.dart';
import '../domain/view.dart';

/// Handles events by updating and persisting projection state.
///
/// [MaterializedView] combines [ViewStateComputation] and
/// [ViewStateRepository].
///
/// - `S`: materialized-view state type
/// - `E`: event type
/// - `M`: metadata type
abstract interface class MaterializedView<S, E, M>
    implements ViewStateComputation<S, E>, ViewStateRepository<E, S, M> {
  /// Handles [event] by fetching current state, computing new state,
  /// and saving it.
  Future<S> handle(E event);

  /// Handles [event] with [metadata].
  Future<(S, M)> handleWithMetadata(E event, M metadata);
}

/// Handles events with optimistic locking over projection state.
///
/// [MaterializedLockingView] combines [ViewStateComputation] and
/// [ViewStateLockingRepository].
///
/// - `S`: materialized-view state type
/// - `E`: event type
/// - `V`: version type
/// - `M`: metadata type
abstract interface class MaterializedLockingView<S, E, V, M>
    implements
        ViewStateComputation<S, E>,
        ViewStateLockingRepository<E, S, V, M> {
  /// Handles [event] with optimistic locking.
  Future<(S, V)> handleOptimistically(E event);

  /// Handles [event] with [metadata] and optimistic locking.
  Future<(S, V, M)> handleOptimisticallyWithMetadata(E event, M metadata);
}

/// Handles events with optimistic locking and event deduplication.
///
/// [MaterializedLockingDeduplicationView] combines [ViewStateComputation] and
/// [ViewStateLockingDeduplicationRepository].
///
/// - `S`: materialized-view state type
/// - `E`: event type
/// - `EV`: event version type
/// - `SV`: state version type
/// - `M`: metadata type
abstract interface class MaterializedLockingDeduplicationView<S, E, EV, SV, M>
    implements
        ViewStateComputation<S, E>,
        ViewStateLockingDeduplicationRepository<E, S, EV, SV, M> {
  /// Handles [eventAndVersion] with optimistic locking and event
  /// deduplication.
  Future<(S, SV)> handleOptimisticallyWithDeduplication(
    (E, EV) eventAndVersion,
  );

  /// Handles [eventAndVersion] with [metadata], optimistic locking, and event
  /// deduplication.
  Future<(S, SV, M)> handleOptimisticallyWithDeduplicationAndMetadata(
    (E, EV) eventAndVersion,
    M metadata,
  );
}

/// Private delegated implementation of [MaterializedView].
///
/// This class composes a [View] and a [ViewStateRepository], forwarding view
/// state computation to `_view` and state persistence to `_repository`.
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _MaterializedView<S, E, M>
    with ViewStateComputation<S, E>
    implements MaterializedView<S, E, M> {
  final View<S, E> _view;
  final ViewStateRepository<E, S, M> _repository;

  _MaterializedView({
    required View<S, E> view,
    required ViewStateRepository<E, S, M> repository,
  }) : _view = view,
       _repository = repository;

  @override
  Evolve<S, E> get evolve => _view.evolve;

  @override
  S get initialState => _view.initialState;

  @override
  Future<S?> fetchState(E event) => _repository.fetchState(event);

  @override
  Future<(S?, M)> fetchStateWithMetadata(E event) =>
      _repository.fetchStateWithMetadata(event);

  @override
  Future<S> save(S state) => _repository.save(state);

  @override
  Future<(S, M)> saveWithMetadata(S state, M metadata) =>
      _repository.saveWithMetadata(state, metadata);

  @override
  Future<S> handle(E event) async {
    final state = await fetchState(event);
    final newState = computeNewState(state, event);
    return save(newState);
  }

  @override
  Future<(S, M)> handleWithMetadata(E event, M metadata) async {
    final (state, _) = await fetchStateWithMetadata(event);
    final newState = computeNewState(state, event);
    return saveWithMetadata(newState, metadata);
  }
}

/// Creates a materialized view from a view and state repository.
MaterializedView<S, E, M> createMaterializedView<S, E, M>({
  required View<S, E> view,
  required ViewStateRepository<E, S, M> viewStateRepository,
}) {
  return _MaterializedView(view: view, repository: viewStateRepository);
}

/// Private delegated implementation of [MaterializedLockingView].
///
/// This class composes a [View] and a [ViewStateLockingRepository], forwarding
/// view state computation to `_view` and state persistence to `_repository`.
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _MaterializedLockingView<S, E, V, M>
    with ViewStateComputation<S, E>
    implements MaterializedLockingView<S, E, V, M> {
  final View<S, E> _view;
  final ViewStateLockingRepository<E, S, V, M> _repository;

  _MaterializedLockingView({
    required View<S, E> view,
    required ViewStateLockingRepository<E, S, V, M> repository,
  }) : _view = view,
       _repository = repository;

  @override
  Evolve<S, E> get evolve => _view.evolve;

  @override
  S get initialState => _view.initialState;

  @override
  Future<(S?, V?)> fetchState(E event) => _repository.fetchState(event);

  @override
  Future<(S?, V?, M)> fetchStateWithMetadata(E event) =>
      _repository.fetchStateWithMetadata(event);

  @override
  Future<(S, V)> save(S state, V? currentStateVersion) =>
      _repository.save(state, currentStateVersion);

  @override
  Future<(S, V, M)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    M metadata,
  ) => _repository.saveWithMetadata(state, currentStateVersion, metadata);

  @override
  Future<(S, V)> handleOptimistically(E event) async {
    final (state, version) = await fetchState(event);
    final newState = computeNewState(state, event);
    return save(newState, version);
  }

  @override
  Future<(S, V, M)> handleOptimisticallyWithMetadata(
    E event,
    M metadata,
  ) async {
    final (state, version, _) = await fetchStateWithMetadata(event);
    final newState = computeNewState(state, event);
    return saveWithMetadata(newState, version, metadata);
  }
}

/// Creates a locking materialized view.
MaterializedLockingView<S, E, V, M> createMaterializedLockingView<S, E, V, M>({
  required View<S, E> view,
  required ViewStateLockingRepository<E, S, V, M> viewStateLockingRepository,
}) {
  return _MaterializedLockingView(
    view: view,
    repository: viewStateLockingRepository,
  );
}

/// Private delegated implementation of [MaterializedLockingDeduplicationView].
///
/// This class composes a [View] and a
/// [ViewStateLockingDeduplicationRepository], forwarding
/// view state computation to `_view` and state persistence to `_repository`.
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _MaterializedLockingDeduplicationView<S, E, EV, SV, M>
    with ViewStateComputation<S, E>
    implements MaterializedLockingDeduplicationView<S, E, EV, SV, M> {
  final View<S, E> _view;
  final ViewStateLockingDeduplicationRepository<E, S, EV, SV, M> _repository;

  _MaterializedLockingDeduplicationView({
    required View<S, E> view,
    required ViewStateLockingDeduplicationRepository<E, S, EV, SV, M>
    repository,
  }) : _view = view,
       _repository = repository;

  @override
  Evolve<S, E> get evolve => _view.evolve;

  @override
  S get initialState => _view.initialState;

  @override
  Future<(S?, SV?)> fetchState(E event) => _repository.fetchState(event);

  @override
  Future<(S?, SV?, M)> fetchStateWithMetadata(E event) =>
      _repository.fetchStateWithMetadata(event);

  @override
  Future<(S, SV)> save(S state, EV eventVersion, SV? currentStateVersion) =>
      _repository.save(state, eventVersion, currentStateVersion);

  @override
  Future<(S, SV, M)> saveWithMetadata(
    S state,
    EV eventVersion,
    SV? currentStateVersion,
    M metadata,
  ) => _repository.saveWithMetadata(
    state,
    eventVersion,
    currentStateVersion,
    metadata,
  );

  @override
  Future<(S, SV)> handleOptimisticallyWithDeduplication(
    (E, EV) eventAndVersion,
  ) async {
    final (event, eventVersion) = eventAndVersion;
    final (state, currentStateVersion) = await fetchState(event);
    final newState = computeNewState(state, event);
    return save(newState, eventVersion, currentStateVersion);
  }

  @override
  Future<(S, SV, M)> handleOptimisticallyWithDeduplicationAndMetadata(
    (E, EV) eventAndVersion,
    M metadata,
  ) async {
    final (event, eventVersion) = eventAndVersion;
    final (state, currentStateVersion, _) = await fetchStateWithMetadata(event);
    final newState = computeNewState(state, event);
    return saveWithMetadata(
      newState,
      eventVersion,
      currentStateVersion,
      metadata,
    );
  }
}

/// Creates a locking deduplicating materialized view.
MaterializedLockingDeduplicationView<S, E, EV, SV, M>
createMaterializedLockingDeduplicationView<S, E, EV, SV, M>({
  required View<S, E> view,
  required ViewStateLockingDeduplicationRepository<E, S, EV, SV, M>
  viewStateLockingDeduplicationRepository,
}) {
  return _MaterializedLockingDeduplicationView(
    view: view,
    repository: viewStateLockingDeduplicationRepository,
  );
}
