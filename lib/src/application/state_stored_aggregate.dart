import 'state_repository.dart';

import '../domain/decider.dart';
import '../domain/function_types.dart';
import '../domain/saga.dart';

/// Computes new state from current state and a command.
///
/// It uses a [Decider] to handle commands based on the current state and
/// produce a new state.
///
/// - `C`: command type
/// - `S`: state type
/// - `E`: event type
mixin StateComputation<C, S, E> implements DeciderContract<C, S, E> {
  /// Computes new state for [command] from the current [state].
  ///
  /// If [state] is `null`, [initialState] is used.
  Future<S> computeNewState(S? state, C command) async {
    var newState = state ?? initialState;

    await for (final event in decide(command, newState)) {
      newState = evolve(newState, event);
    }

    return newState;
  }
}

/// Computes state and recursively handles saga-produced commands.
///
/// It uses a [Decider] and a [Saga] to handle commands based on the current
/// state and produce a new state. The saga reacts to newly emitted events and
/// recursively sends follow-up commands within the same transaction boundary.
///
/// - `C`: command type
/// - `S`: state type
/// - `E`: event type
mixin StateOrchestratingComputation<C, S, E>
    implements StateComputation<C, S, E>, SagaContract<E, C> {
  @override
  Future<S> computeNewState(S? state, C command) async {
    final currentState = state ?? initialState;
    final events = await decide(command, currentState).toList();

    var newState = events.fold<S>(
      currentState,
      (state, event) => evolve(state, event),
    );

    for (final event in events) {
      await for (final nextCommand in react(event)) {
        newState = await computeNewState(newState, nextCommand);
      }
    }

    return newState;
  }
}

/// Handles commands by loading, computing, and saving state.
///
/// Uses or delegates to a [Decider] and a [StateRepository] to handle
/// commands and produce a new state.
///
/// To handle a command, the aggregate:
/// 1. fetches the current state via [fetchState]
/// 2. computes the new state via [computeNewState]
/// 3. stores the new state via [save]
///
/// [StateStoredAggregate] combines [StateComputation] and [StateRepository].
abstract interface class StateStoredAggregate<C, S, E, CM, SM>
    implements StateComputation<C, S, E>, StateRepository<C, S, CM, SM> {
  /// Handles [command] by fetching current state, computing new state,
  /// and saving it.
  Future<S> handle(C command);

  /// Handles [command] with [metadata].
  Future<(S, SM)> handleWithMetadata(C command, CM metadata);
}

/// Handles commands with optimistic locking over stored state.
///
/// Uses or delegates to a [Decider] and a [StateLockingRepository] to handle
/// commands and produce a new state with optimistic locking.
///
/// [StateStoredLockingAggregate] combines [StateComputation] and
/// [StateLockingRepository].
abstract interface class StateStoredLockingAggregate<C, S, E, V, CM, SM>
    implements
        StateComputation<C, S, E>,
        StateLockingRepository<C, S, V, CM, SM> {
  /// Handles [command] with optimistic locking.
  Future<(S, V)> handleOptimistically(C command);

  /// Handles [command] with [metadata] and optimistic locking.
  Future<(S, V, SM)> handleOptimisticallyWithMetadata(C command, CM metadata);
}

/// Handles commands and saga-produced follow-up commands over stored state.
///
/// Uses or delegates to a [Decider], a [Saga], and a [StateRepository] to
/// handle commands and produce a new state.
///
/// [StateStoredOrchestratingAggregate] combines
/// [StateOrchestratingComputation] and [StateRepository].
abstract interface class StateStoredOrchestratingAggregate<C, S, E, CM, SM>
    implements
        StateOrchestratingComputation<C, S, E>,
        StateRepository<C, S, CM, SM> {
  /// Handles [command] by fetching current state, computing new state,
  /// and saving it.
  Future<S> handle(C command);

  /// Handles [command] with [metadata].
  Future<(S, SM)> handleWithMetadata(C command, CM metadata);
}

/// Handles orchestrated commands with optimistic state locking.
///
/// Uses or delegates to a [Decider], a [Saga], and a
/// [StateLockingRepository] to handle commands and produce a new state with
/// optimistic locking.
abstract interface class StateStoredLockingOrchestratingAggregate<
  C,
  S,
  E,
  V,
  CM,
  SM
>
    implements
        StateOrchestratingComputation<C, S, E>,
        StateLockingRepository<C, S, V, CM, SM> {
  /// Handles [command] with optimistic locking.
  Future<(S, V)> handleOptimistically(C command);

  /// Handles [command] with [metadata] and optimistic locking.
  Future<(S, V, SM)> handleOptimisticallyWithMetadata(C command, CM metadata);
}

/// Private delegated implementation of [StateStoredAggregate].
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _StateStoredAggregate<C, S, E, CM, SM>
    with StateComputation<C, S, E>
    implements StateStoredAggregate<C, S, E, CM, SM> {
  _StateStoredAggregate({
    required DeciderContract<C, S, E> decider,
    required StateRepository<C, S, CM, SM> stateRepository,
  }) : _decider = decider,
       _stateRepository = stateRepository;

  final DeciderContract<C, S, E> _decider;
  final StateRepository<C, S, CM, SM> _stateRepository;

  @override
  Decide<C, S, E> get decide => _decider.decide;

  @override
  Evolve<S, E> get evolve => _decider.evolve;

  @override
  S get initialState => _decider.initialState;

  @override
  Future<S?> fetchState(C command) => _stateRepository.fetchState(command);

  @override
  Future<(S?, SM)> fetchStateWithMetadata(C command) =>
      _stateRepository.fetchStateWithMetadata(command);

  @override
  Future<S> save(S state) => _stateRepository.save(state);

  @override
  Future<(S, SM)> saveWithMetadata(S state, CM metadata) =>
      _stateRepository.saveWithMetadata(state, metadata);

  @override
  Future<S> handle(C command) async {
    final state = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState);
  }

  @override
  Future<(S, SM)> handleWithMetadata(C command, CM metadata) async {
    final (state, _) = await fetchStateWithMetadata(command);
    final newState = await computeNewState(state, command);
    return saveWithMetadata(newState, metadata);
  }
}

/// Creates a state-stored aggregate from a decider and state repository.
StateStoredAggregate<C, S, E, CM, SM>
createStateStoredAggregate<C, S, E, CM, SM>({
  required DeciderContract<C, S, E> decider,
  required StateRepository<C, S, CM, SM> stateRepository,
}) {
  return _StateStoredAggregate(
    decider: decider,
    stateRepository: stateRepository,
  );
}

/// Private delegated implementation of [StateStoredLockingAggregate].
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _StateStoredLockingAggregate<C, S, E, V, CM, SM>
    with StateComputation<C, S, E>
    implements StateStoredLockingAggregate<C, S, E, V, CM, SM> {
  _StateStoredLockingAggregate({
    required DeciderContract<C, S, E> decider,
    required StateLockingRepository<C, S, V, CM, SM> stateRepository,
  }) : _decider = decider,
       _stateRepository = stateRepository;

  final DeciderContract<C, S, E> _decider;
  final StateLockingRepository<C, S, V, CM, SM> _stateRepository;

  @override
  Decide<C, S, E> get decide => _decider.decide;

  @override
  Evolve<S, E> get evolve => _decider.evolve;

  @override
  S get initialState => _decider.initialState;

  @override
  Future<(S?, V?)> fetchState(C command) =>
      _stateRepository.fetchState(command);

  @override
  Future<(S?, V?, SM)> fetchStateWithMetadata(C command) =>
      _stateRepository.fetchStateWithMetadata(command);

  @override
  Future<(S, V)> save(S state, V? currentStateVersion) =>
      _stateRepository.save(state, currentStateVersion);

  @override
  Future<(S, V, SM)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    CM metadata,
  ) => _stateRepository.saveWithMetadata(state, currentStateVersion, metadata);

  @override
  Future<(S, V)> handleOptimistically(C command) async {
    final (state, version) = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState, version);
  }

  @override
  Future<(S, V, SM)> handleOptimisticallyWithMetadata(
    C command,
    CM metadata,
  ) async {
    final (state, version, _) = await fetchStateWithMetadata(command);
    final newState = await computeNewState(state, command);
    return saveWithMetadata(newState, version, metadata);
  }
}

/// Creates a locking state-stored aggregate.
StateStoredLockingAggregate<C, S, E, V, CM, SM>
createStateStoredLockingAggregate<C, S, E, V, CM, SM>({
  required DeciderContract<C, S, E> decider,
  required StateLockingRepository<C, S, V, CM, SM> stateRepository,
}) {
  return _StateStoredLockingAggregate(
    decider: decider,
    stateRepository: stateRepository,
  );
}

/// Private delegated implementation of [StateStoredOrchestratingAggregate].
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _StateStoredOrchestratingAggregate<C, S, E, CM, SM>
    with StateOrchestratingComputation<C, S, E>
    implements StateStoredOrchestratingAggregate<C, S, E, CM, SM> {
  _StateStoredOrchestratingAggregate({
    required DeciderContract<C, S, E> decider,
    required StateRepository<C, S, CM, SM> stateRepository,
    required SagaContract<E, C> saga,
  }) : _decider = decider,
       _stateRepository = stateRepository,
       _saga = saga;

  final DeciderContract<C, S, E> _decider;
  final StateRepository<C, S, CM, SM> _stateRepository;
  final SagaContract<E, C> _saga;

  @override
  Decide<C, S, E> get decide => _decider.decide;

  @override
  Evolve<S, E> get evolve => _decider.evolve;

  @override
  S get initialState => _decider.initialState;

  @override
  React<E, C> get react => _saga.react;

  @override
  Future<S?> fetchState(C command) => _stateRepository.fetchState(command);

  @override
  Future<(S?, SM)> fetchStateWithMetadata(C command) =>
      _stateRepository.fetchStateWithMetadata(command);

  @override
  Future<S> save(S state) => _stateRepository.save(state);

  @override
  Future<(S, SM)> saveWithMetadata(S state, CM metadata) =>
      _stateRepository.saveWithMetadata(state, metadata);

  @override
  Future<S> handle(C command) async {
    final state = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState);
  }

  @override
  Future<(S, SM)> handleWithMetadata(C command, CM metadata) async {
    final (state, _) = await fetchStateWithMetadata(command);
    final newState = await computeNewState(state, command);
    return saveWithMetadata(newState, metadata);
  }
}

/// Creates an orchestrating state-stored aggregate.
StateStoredOrchestratingAggregate<C, S, E, CM, SM>
createStateStoredOrchestratingAggregate<C, S, E, CM, SM>({
  required DeciderContract<C, S, E> decider,
  required StateRepository<C, S, CM, SM> stateRepository,
  required SagaContract<E, C> saga,
}) {
  return _StateStoredOrchestratingAggregate(
    decider: decider,
    stateRepository: stateRepository,
    saga: saga,
  );
}

/// Private delegated implementation of
/// [StateStoredLockingOrchestratingAggregate].
///
/// It is the Dart replacement for Kotlin's anonymous object expression with
/// interface delegation.
final class _StateStoredLockingOrchestratingAggregate<C, S, E, V, CM, SM>
    with StateOrchestratingComputation<C, S, E>
    implements StateStoredLockingOrchestratingAggregate<C, S, E, V, CM, SM> {
  _StateStoredLockingOrchestratingAggregate({
    required DeciderContract<C, S, E> decider,
    required StateLockingRepository<C, S, V, CM, SM> stateRepository,
    required SagaContract<E, C> saga,
  }) : _decider = decider,
       _stateRepository = stateRepository,
       _saga = saga;

  final DeciderContract<C, S, E> _decider;
  final StateLockingRepository<C, S, V, CM, SM> _stateRepository;
  final SagaContract<E, C> _saga;

  @override
  Decide<C, S, E> get decide => _decider.decide;

  @override
  Evolve<S, E> get evolve => _decider.evolve;

  @override
  S get initialState => _decider.initialState;

  @override
  React<E, C> get react => _saga.react;

  @override
  Future<(S?, V?)> fetchState(C command) =>
      _stateRepository.fetchState(command);

  @override
  Future<(S?, V?, SM)> fetchStateWithMetadata(C command) =>
      _stateRepository.fetchStateWithMetadata(command);

  @override
  Future<(S, V)> save(S state, V? currentStateVersion) =>
      _stateRepository.save(state, currentStateVersion);

  @override
  Future<(S, V, SM)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    CM metadata,
  ) => _stateRepository.saveWithMetadata(state, currentStateVersion, metadata);

  @override
  Future<(S, V)> handleOptimistically(C command) async {
    final (state, version) = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState, version);
  }

  @override
  Future<(S, V, SM)> handleOptimisticallyWithMetadata(
    C command,
    CM metadata,
  ) async {
    final (state, version, _) = await fetchStateWithMetadata(command);
    final newState = await computeNewState(state, command);
    return saveWithMetadata(newState, version, metadata);
  }
}

/// Creates a locking orchestrating state-stored aggregate.
StateStoredLockingOrchestratingAggregate<C, S, E, V, CM, SM>
createStateStoredLockingOrchestratingAggregate<C, S, E, V, CM, SM>({
  required DeciderContract<C, S, E> decider,
  required StateLockingRepository<C, S, V, CM, SM> stateRepository,
  required SagaContract<E, C> saga,
}) {
  return _StateStoredLockingOrchestratingAggregate(
    decider: decider,
    stateRepository: stateRepository,
    saga: saga,
  );
}
