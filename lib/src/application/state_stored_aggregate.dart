import 'state_repository.dart';

import '../domain/decider.dart';
import '../domain/function_types.dart';
import '../domain/saga.dart';

/// Formalizes the `State Computation` algorithm for state-stored systems.
///
/// It uses a [Decider] to handle commands based on the current state and
/// produce a new state.
///
/// - `C`: command type
/// - `S`: state type
/// - `E`: event type
///
/// Original author: Ivan Dugalic (`@idugalic`)
/// Ported to Dart by github user `@dclimber`.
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

/// Formalizes the `Orchestrating State Computation` algorithm.
///
/// It uses a [Decider] and a [Saga] to handle commands based on the current
/// state and produce a new state. The saga reacts to newly emitted events and
/// recursively sends follow-up commands within the same transaction boundary.
///
/// - `C`: command type
/// - `S`: state type
/// - `E`: event type
///
/// Original author: Ivan Dugalic (`@idugalic`)
/// Ported to Dart by github user `@dclimber`.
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

/// State-stored aggregate.
///
/// Uses or delegates to a [Decider] and a [StateRepository] to handle
/// commands and produce a new state.
///
/// To handle a command, the aggregate:
/// 1. fetches the current state via [fetchState]
/// 2. computes the new state via [computeNewState]
/// 3. stores the new state via [save]
///
/// [StateStoredAggregate] combines [StateComputation] and [StateRepository],
/// clearly communicating that it is composed of these two behaviors.
abstract interface class StateStoredAggregate<C, S, E, CM, SM>
    implements StateComputation<C, S, E>, StateRepository<C, S, CM, SM> {
  /// Handles [command] by fetching current state, computing new state,
  /// and saving it.
  Future<S> handle(C command);

  /// Handles [command] with [metaData].
  Future<(S, SM)> handleWithMetaData(C command, CM metaData);
}

/// Locking state-stored aggregate.
///
/// Uses or delegates to a [Decider] and a [StateLockingRepository] to handle
/// commands and produce a new state with optimistic locking.
///
/// [StateStoredLockingAggregate] combines [StateComputation] and
/// [StateLockingRepository], clearly communicating that it is composed of
/// these two behaviors.
abstract interface class StateStoredLockingAggregate<C, S, E, V, CM, SM>
    implements
        StateComputation<C, S, E>,
        StateLockingRepository<C, S, V, CM, SM> {
  /// Handles [command] with optimistic locking.
  Future<(S, V)> handleOptimistically(C command);

  /// Handles [command] with [metaData] and optimistic locking.
  Future<(S, V, SM)> handleOptimisticallyWithMetaData(C command, CM metaData);
}

/// Orchestrating state-stored aggregate.
///
/// Uses or delegates to a [Decider], a [Saga], and a [StateRepository] to
/// handle commands and produce a new state.
///
/// [StateStoredOrchestratingAggregate] combines
/// [StateOrchestratingComputation] and [StateRepository], clearly
/// communicating that it is composed of these two behaviors.
abstract interface class StateStoredOrchestratingAggregate<C, S, E, CM, SM>
    implements
        StateOrchestratingComputation<C, S, E>,
        StateRepository<C, S, CM, SM> {
  /// Handles [command] by fetching current state, computing new state,
  /// and saving it.
  Future<S> handle(C command);

  /// Handles [command] with [metaData].
  Future<(S, SM)> handleWithMetaData(C command, CM metaData);
}

/// Orchestrating locking state-stored aggregate.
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

  /// Handles [command] with [metaData] and optimistic locking.
  Future<(S, V, SM)> handleOptimisticallyWithMetaData(C command, CM metaData);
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
  Future<(S?, SM)> fetchStateWithMetaData(C command) =>
      _stateRepository.fetchStateWithMetaData(command);

  @override
  Future<S> save(S state) => _stateRepository.save(state);

  @override
  Future<(S, SM)> saveWithMetaData(S state, CM metaData) =>
      _stateRepository.saveWithMetaData(state, metaData);

  @override
  Future<S> handle(C command) async {
    final state = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState);
  }

  @override
  Future<(S, SM)> handleWithMetaData(C command, CM metaData) async {
    final (state, _) = await fetchStateWithMetaData(command);
    final newState = await computeNewState(state, command);
    return saveWithMetaData(newState, metaData);
  }
}

/// State-stored aggregate constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it cleanly with composition.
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
  Future<(S?, V?, SM)> fetchStateWithMetaData(C command) =>
      _stateRepository.fetchStateWithMetaData(command);

  @override
  Future<(S, V)> save(S state, V? currentStateVersion) =>
      _stateRepository.save(state, currentStateVersion);

  @override
  Future<(S, V, SM)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    CM metaData,
  ) => _stateRepository.saveWithMetaData(state, currentStateVersion, metaData);

  @override
  Future<(S, V)> handleOptimistically(C command) async {
    final (state, version) = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState, version);
  }

  @override
  Future<(S, V, SM)> handleOptimisticallyWithMetaData(
    C command,
    CM metaData,
  ) async {
    final (state, version, _) = await fetchStateWithMetaData(command);
    final newState = await computeNewState(state, command);
    return saveWithMetaData(newState, version, metaData);
  }
}

/// Locking state-stored aggregate constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it cleanly with composition.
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
  Future<(S?, SM)> fetchStateWithMetaData(C command) =>
      _stateRepository.fetchStateWithMetaData(command);

  @override
  Future<S> save(S state) => _stateRepository.save(state);

  @override
  Future<(S, SM)> saveWithMetaData(S state, CM metaData) =>
      _stateRepository.saveWithMetaData(state, metaData);

  @override
  Future<S> handle(C command) async {
    final state = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState);
  }

  @override
  Future<(S, SM)> handleWithMetaData(C command, CM metaData) async {
    final (state, _) = await fetchStateWithMetaData(command);
    final newState = await computeNewState(state, command);
    return saveWithMetaData(newState, metaData);
  }
}

/// Orchestrating state-stored aggregate constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it cleanly with composition.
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
  Future<(S?, V?, SM)> fetchStateWithMetaData(C command) =>
      _stateRepository.fetchStateWithMetaData(command);

  @override
  Future<(S, V)> save(S state, V? currentStateVersion) =>
      _stateRepository.save(state, currentStateVersion);

  @override
  Future<(S, V, SM)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    CM metaData,
  ) => _stateRepository.saveWithMetaData(state, currentStateVersion, metaData);

  @override
  Future<(S, V)> handleOptimistically(C command) async {
    final (state, version) = await fetchState(command);
    final newState = await computeNewState(state, command);
    return save(newState, version);
  }

  @override
  Future<(S, V, SM)> handleOptimisticallyWithMetaData(
    C command,
    CM metaData,
  ) async {
    final (state, version, _) = await fetchStateWithMetaData(command);
    final newState = await computeNewState(state, command);
    return saveWithMetaData(newState, version, metaData);
  }
}

/// Orchestrating locking state-stored aggregate constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it cleanly with composition.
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
