import 'function_types.dart';
import 'view_state_repository.dart';
import '../domain/function_types.dart';
import '../domain/view.dart';

/// Materialized view uses or delegates to a view, via
/// [ViewStateComputation]`<S, E>`, to handle events of type `E`
/// and to maintain a state of projection(s) as a result.
///
/// [MaterializedView] extends [ViewStateComputation] and
/// [ViewStateRepository], clearly communicating that it is composed of
/// these two behaviors.
///
/// - `S`: Materialized View state of type `S`
/// - `E`: Events of type `E` that are handled by the Materialized View
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Иван Дугалић / Ivan Dugalic / @idugalic.
abstract interface class MaterializedView<S, E, M>
    implements ViewStateComputation<S, E>, ViewStateRepository<E, S, M> {
  /// Handles [event] by fetching current state, computing new state,
  /// and saving it.
  Future<S> handle(E event);

  /// Handles [event] with [metaData].
  Future<(S, M)> handleWithMetaData(E event, M metaData);
}

/// Materialized view uses or delegates to a view, via
/// [ViewStateComputation]`<S, E>`, to handle events of type `E`
/// and to maintain a state of projection(s) as a result.
///
/// [MaterializedLockingView] extends [ViewStateComputation] and
/// [ViewStateLockingRepository] interfaces, clearly communicating that it is
/// composed of these two behaviors.
///
/// - `S`: Materialized View state of type `S`
/// - `E`: Events of type `E` that are handled by the Materialized View
/// - `V`: Version
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Иван Дугалић / Ivan Dugalic / @idugalic.
abstract interface class MaterializedLockingView<S, E, V, M>
    implements
        ViewStateComputation<S, E>,
        ViewStateLockingRepository<E, S, V, M> {
  /// Handles [event] with optimistic locking.
  Future<(S, V)> handleOptimistically(E event);

  /// Handles [event] with [metaData] and optimistic locking.
  Future<(S, V, M)> handleOptimisticallyWithMetaData(E event, M metaData);
}

/// Materialized view uses or delegates to a view, via
/// [ViewStateComputation]`<S, E>`, to handle events of type `E`
/// and to maintain a state of projection(s) as a result.
///
/// [MaterializedLockingDeduplicationView] extends [ViewStateComputation] and
/// [ViewStateLockingDeduplicationRepository] interfaces, clearly communicating
/// that it is composed of these two behaviors.
///
/// - `S`: Materialized View state of type `S`
/// - `E`: Events of type `E` that are handled by the Materialized View
/// - `EV`: Event Version
/// - `SV`: State version
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Иван Дугалић / Ivan Dugalic / @idugalic.
abstract interface class MaterializedLockingDeduplicationView<S, E, EV, SV, M>
    implements
        ViewStateComputation<S, E>,
        ViewStateLockingDeduplicationRepository<E, S, EV, SV, M> {
  /// Handles [eventAndVersion] with optimistic locking and event
  /// deduplication.
  Future<(S, SV)> handleOptimisticallyWithDeduplication(
    (E, EV) eventAndVersion,
  );

  /// Handles [eventAndVersion] with [metaData], optimistic locking, and event
  /// deduplication.
  Future<(S, SV, M)> handleOptimisticallyWithDeduplicationAndMetaData(
    (E, EV) eventAndVersion,
    M metaData,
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
  Future<(S?, M)> fetchStateWithMetaData(E event) =>
      _repository.fetchStateWithMetaData(event);

  @override
  Future<S> save(S state) => _repository.save(state);

  @override
  Future<(S, M)> saveWithMetaData(S state, M metaData) =>
      _repository.saveWithMetaData(state, metaData);

  @override
  Future<S> handle(E event) async {
    final state = await fetchState(event);
    final newState = computeNewState(state, event);
    return save(newState);
  }

  @override
  Future<(S, M)> handleWithMetaData(E event, M metaData) async {
    final (state, _) = await fetchStateWithMetaData(event);
    final newState = computeNewState(state, event);
    return saveWithMetaData(newState, metaData);
  }
}

/// Materialized View constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it natively, requiring
/// zero boilerplate code.
///
/// - `S`: Aggregate state of type `S`
/// - `E`: Events of type `E` that are used internally to build or fold new
///   state
/// - `view`: a view component of type [View]`<S, E>`
/// - `viewStateRepository`: interface for `S`tate management/persistence - dependencies by delegation
///
/// Returns an object of type [MaterializedView]`<S, E>`.
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Иван Дугалић / Ivan Dugalic / @idugalic.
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
  Future<(S?, V?, M)> fetchStateWithMetaData(E event) =>
      _repository.fetchStateWithMetaData(event);

  @override
  Future<(S, V)> save(S state, V? currentStateVersion) =>
      _repository.save(state, currentStateVersion);

  @override
  Future<(S, V, M)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    M metaData,
  ) => _repository.saveWithMetaData(state, currentStateVersion, metaData);

  @override
  Future<(S, V)> handleOptimistically(E event) async {
    final (state, version) = await fetchState(event);
    final newState = computeNewState(state, event);
    return save(newState, version);
  }

  @override
  Future<(S, V, M)> handleOptimisticallyWithMetaData(
    E event,
    M metaData,
  ) async {
    final (state, version, _) = await fetchStateWithMetaData(event);
    final newState = computeNewState(state, event);
    return saveWithMetaData(newState, version, metaData);
  }
}

/// Materialized Locking View constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it natively, requiring
/// zero boilerplate code.
///
/// - `S`: Aggregate state of type `S`
/// - `E`: Events of type `E` that are used internally to build or fold new
///   state
/// - `V`: Version
/// - `view`: a view component of type [View]`<S, E>`
/// - `viewStateLockingRepository`: interface for `S`tate management/persistence - dependencies by delegation
///
/// Returns an object of type [MaterializedLockingView]`<S, E, V>`.
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Иван Дугалић / Ivan Dugalic / @idugalic.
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
  Future<(S?, SV?, M)> fetchStateWithMetaData(E event) =>
      _repository.fetchStateWithMetaData(event);

  @override
  Future<(S, SV)> save(S state, EV eventVersion, SV? currentStateVersion) =>
      _repository.save(state, eventVersion, currentStateVersion);

  @override
  Future<(S, SV, M)> saveWithMetaData(
    S state,
    EV eventVersion,
    SV? currentStateVersion,
    M metaData,
  ) => _repository.saveWithMetaData(
    state,
    eventVersion,
    currentStateVersion,
    metaData,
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
  Future<(S, SV, M)> handleOptimisticallyWithDeduplicationAndMetaData(
    (E, EV) eventAndVersion,
    M metaData,
  ) async {
    final (event, eventVersion) = eventAndVersion;
    final (state, currentStateVersion, _) = await fetchStateWithMetaData(event);
    final newState = computeNewState(state, event);
    return saveWithMetaData(
      newState,
      eventVersion,
      currentStateVersion,
      metaData,
    );
  }
}

/// Materialized Locking Deduplication View constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it natively, requiring
/// zero boilerplate code.
///
/// - `S`: Aggregate state of type `S`
/// - `E`: Events of type `E` that are used internally to build or fold new
///   state
/// - `EV`: Event Version
/// - `SV`: State Version
/// - `view`: a view component of type [View]`<S, E>`
/// - `viewStateLockingDeduplicationRepository`: interface for `S`tate
///   management/persistence - dependencies by delegation
///
/// Returns an object of type
/// [MaterializedLockingDeduplicationView]`<S, E, EV, SV>`.
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Иван Дугалић / Ivan Dugalic / @idugalic.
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
