import 'event_repository.dart';

import '../domain/decider.dart';
import '../domain/function_types.dart';
import '../domain/saga.dart';

/// Computes new events from prior events and a command.
///
/// It uses a [Decider] to handle commands based on the current event stream
/// and produce new events.
///
/// - `C`: command type
/// - `S`: state type
/// - `E`: event type
mixin EventComputation<C, S, E> implements DeciderContract<C, S, E> {
  /// Computes new events for [command] from the current [events] stream.
  ///
  /// The current state is reconstructed by folding [events] with [evolve],
  /// starting from [initialState]. The resulting state is then passed to
  /// [decide] to produce new events.
  Stream<E> computeNewEvents(Stream<E> events, C command) async* {
    final currentState = await events.fold<S>(
      initialState,
      (state, event) => evolve(state, event),
    );

    yield* decide(command, currentState);
  }
}

/// Computes events and recursively handles saga-produced commands.
///
/// It uses a [Decider] and a [Saga] to handle commands based on the current
/// event stream and produce new events. The saga reacts to newly emitted events
/// and recursively sends follow-up commands within the same transaction
/// boundary.
///
/// - `C`: command type
/// - `S`: state type
/// - `E`: event type
mixin EventOrchestratingComputation<C, S, E>
    implements EventComputation<C, S, E>, SagaContract<E, C> {
  @override
  Stream<E> computeNewEvents(Stream<E> events, C command) async* {
    final currentState = await events.fold<S>(
      initialState,
      (state, event) => evolve(state, event),
    );

    yield* decide(command, currentState);
  }

  /// Computes new events for [command] from the current [events] stream,
  /// recursively orchestrating follow-up commands via [react].
  Stream<E> computeNewEventsByOrchestrating(
    Stream<E> events,
    C command,
    Stream<E> Function(C command) fetchEvents,
  ) async* {
    final resultingEvents = await _computeNewEventsByOrchestrating(
      await events.toList(),
      command,
      fetchEvents,
    );

    yield* Stream<E>.fromIterable(resultingEvents);
  }

  Future<List<E>> _computeNewEventsByOrchestrating(
    List<E> events,
    C command,
    Stream<E> Function(C command) fetchEvents,
  ) async {
    final currentState = events.fold<S>(
      initialState,
      (state, event) => evolve(state, event),
    );
    final resultingEvents = await decide(command, currentState).toList();
    final allResultingEvents = <E>[...resultingEvents];

    for (final event in resultingEvents) {
      await for (final nextCommand in react(event)) {
        final previousEvents = List<E>.from(allResultingEvents);
        final fetchedEvents = await fetchEvents(nextCommand).toList();
        final newEvents = await _computeNewEventsByOrchestrating(
          [...fetchedEvents, ...previousEvents],
          nextCommand,
          fetchEvents,
        );
        allResultingEvents.addAll(newEvents);
      }
    }

    return allResultingEvents;
  }
}

/// Handles commands by loading, computing, and saving events.
///
/// Uses or delegates to a [Decider] and an [EventRepository] to handle
/// commands and produce events.
///
/// To handle a command, the aggregate:
/// 1. fetches the current events via [fetchEvents]
/// 2. reconstructs state and computes new events via [computeNewEvents]
/// 3. stores the new events via [save]
///
/// [EventSourcingAggregate] combines [EventComputation] and [EventRepository].
///
/// - `C`: command type
/// - `S`: aggregate state type
/// - `E`: event type
abstract interface class EventSourcingAggregate<C, S, E, CM, EM>
    implements EventRepository<C, E, CM, EM>, DeciderContract<C, S, E> {
  /// Computes new events for [command] from the current [events] stream.
  Stream<E> computeNewEvents(Stream<E> events, C command);

  /// Handles [command] by fetching current events, computing new events,
  /// and saving them.
  Stream<E> handle(C command);
}

/// Handles commands and recursively persists saga-produced follow-up events.
///
/// Uses or delegates to a [Decider], a [Saga], and an [EventRepository] to
/// handle commands and produce events.
///
/// [EventSourcingOrchestratingAggregate] combines
/// [EventOrchestratingComputation] and [EventRepository].
abstract interface class EventSourcingOrchestratingAggregate<C, S, E, CM, EM>
    implements
        EventSourcingAggregate<C, S, E, CM, EM>,
        EventOrchestratingComputation<C, S, E> {}

/// Handles commands with optimistic locking over an event stream.
///
/// Uses or delegates to a [Decider] and an [EventLockingRepository] to handle
/// commands and produce events.
///
/// To handle a command, the aggregate:
/// 1. fetches the current events via [fetchEvents]
/// 2. reconstructs state and computes new events via [computeNewEvents]
/// 3. stores the new events via [save]
///
/// This aggregate enables `optimistic locking` explicitly. If you fetch an
/// event stream from storage, the application records its version. You can
/// append new events only if that version has not changed in storage.
///
/// [EventSourcingLockingAggregate] combines [EventComputation] and
/// [EventLockingRepository].
///
/// - `C`: command type
/// - `S`: aggregate state type
/// - `E`: event type
/// - `V`: version type
abstract interface class EventSourcingLockingAggregate<C, S, E, V, CM, EM>
    implements
        EventComputation<C, S, E>,
        EventLockingRepository<C, E, V, CM, EM> {
  /// Handles [command] by fetching current events, computing new events,
  /// and saving them optimistically.
  Stream<(E, V)> handleOptimistically(C command);
}

/// Handles orchestrated commands with optimistic event-stream locking.
///
/// Uses or delegates to a [Decider], a [Saga], and an
/// [EventLockingRepository] to handle commands and produce events with
/// optimistic locking.
abstract interface class EventSourcingLockingOrchestratingAggregate<
  C,
  S,
  E,
  V,
  CM,
  EM
>
    implements
        EventSourcingLockingAggregate<C, S, E, V, CM, EM>,
        EventOrchestratingComputation<C, S, E> {}

/// Creates an [EventSourcingAggregate] from a decider and event repository.
EventSourcingAggregate<C, S, E, CM, EM>
createEventSourcingAggregate<C, S, E, CM, EM>({
  required DeciderContract<C, S, E> decider,
  required EventRepository<C, E, CM, EM> eventRepository,
}) {
  return _EventSourcingAggregate(
    decider: decider,
    eventRepository: eventRepository,
  );
}

/// Creates an orchestrating event-sourcing aggregate.
EventSourcingOrchestratingAggregate<C, S, E, CM, EM>
createEventSourcingOrchestratingAggregate<C, S, E, CM, EM>({
  required DeciderContract<C, S, E> decider,
  required EventRepository<C, E, CM, EM> eventRepository,
  required SagaContract<E, C> saga,
}) {
  return _EventSourcingOrchestratingAggregate(
    decider: decider,
    eventRepository: eventRepository,
    saga: saga,
  );
}

final class _EventSourcingAggregate<C, S, E, CM, EM>
    with EventComputation<C, S, E>
    implements EventSourcingAggregate<C, S, E, CM, EM> {
  _EventSourcingAggregate({
    required DeciderContract<C, S, E> decider,
    required EventRepository<C, E, CM, EM> eventRepository,
  }) : _decider = decider,
       _eventRepository = eventRepository;

  final DeciderContract<C, S, E> _decider;
  final EventRepository<C, E, CM, EM> _eventRepository;

  @override
  Decide<C, S, E> get decide => _decider.decide;

  @override
  Evolve<S, E> get evolve => _decider.evolve;

  @override
  S get initialState => _decider.initialState;

  @override
  Stream<E> fetchEvents(C command) => _eventRepository.fetchEvents(command);

  @override
  Stream<(E, EM)> fetchEventsWithMetadata(C command) =>
      _eventRepository.fetchEventsWithMetadata(command);

  @override
  Stream<E> save(Stream<E> events) => _eventRepository.save(events);

  @override
  Stream<(E, EM)> saveWithMetadata(Stream<E> events, CM metadata) =>
      _eventRepository.saveWithMetadata(events, metadata);

  @override
  Stream<E> handle(C command) {
    final currentEvents = fetchEvents(command);
    final newEvents = computeNewEvents(currentEvents, command);
    return save(newEvents);
  }
}

final class _EventSourcingOrchestratingAggregate<C, S, E, CM, EM>
    with EventOrchestratingComputation<C, S, E>
    implements EventSourcingOrchestratingAggregate<C, S, E, CM, EM> {
  _EventSourcingOrchestratingAggregate({
    required DeciderContract<C, S, E> decider,
    required EventRepository<C, E, CM, EM> eventRepository,
    required SagaContract<E, C> saga,
  }) : _decider = decider,
       _eventRepository = eventRepository,
       _saga = saga;

  final DeciderContract<C, S, E> _decider;
  final EventRepository<C, E, CM, EM> _eventRepository;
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
  Stream<E> fetchEvents(C command) => _eventRepository.fetchEvents(command);

  @override
  Stream<(E, EM)> fetchEventsWithMetadata(C command) =>
      _eventRepository.fetchEventsWithMetadata(command);

  @override
  Stream<E> save(Stream<E> events) => _eventRepository.save(events);

  @override
  Stream<(E, EM)> saveWithMetadata(Stream<E> events, CM metadata) =>
      _eventRepository.saveWithMetadata(events, metadata);

  @override
  Stream<E> handle(C command) {
    final currentEvents = fetchEvents(command);
    final newEvents = computeNewEventsByOrchestrating(
      currentEvents,
      command,
      fetchEvents,
    );
    return save(newEvents);
  }
}

/// Creates a locking event-sourcing aggregate.
EventSourcingLockingAggregate<C, S, E, V, CM, EM>
createEventSourcingLockingAggregate<C, S, E, V, CM, EM>({
  required DeciderContract<C, S, E> decider,
  required EventLockingRepository<C, E, V, CM, EM> eventRepository,
}) {
  return _EventSourcingLockingAggregate(
    decider: decider,
    eventRepository: eventRepository,
  );
}

/// Creates a locking orchestrating event-sourcing aggregate.
EventSourcingLockingOrchestratingAggregate<C, S, E, V, CM, EM>
createEventSourcingLockingOrchestratingAggregate<C, S, E, V, CM, EM>({
  required DeciderContract<C, S, E> decider,
  required EventLockingRepository<C, E, V, CM, EM> eventRepository,
  required SagaContract<E, C> saga,
}) {
  return _EventSourcingLockingOrchestratingAggregate(
    decider: decider,
    eventRepository: eventRepository,
    saga: saga,
  );
}

final class _EventSourcingLockingAggregate<C, S, E, V, CM, EM>
    with EventComputation<C, S, E>
    implements EventSourcingLockingAggregate<C, S, E, V, CM, EM> {
  _EventSourcingLockingAggregate({
    required DeciderContract<C, S, E> decider,
    required EventLockingRepository<C, E, V, CM, EM> eventRepository,
  }) : _decider = decider,
       _eventRepository = eventRepository;

  final DeciderContract<C, S, E> _decider;
  final EventLockingRepository<C, E, V, CM, EM> _eventRepository;

  @override
  Decide<C, S, E> get decide => _decider.decide;

  @override
  Evolve<S, E> get evolve => _decider.evolve;

  @override
  S get initialState => _decider.initialState;

  @override
  Stream<(E, V)> fetchEvents(C command) =>
      _eventRepository.fetchEvents(command);

  @override
  Stream<(E, V, EM)> fetchEventsWithMetadata(C command) =>
      _eventRepository.fetchEventsWithMetadata(command);

  @override
  LatestVersionProvider<E, V> get latestVersionProvider =>
      _eventRepository.latestVersionProvider;

  @override
  Stream<(E, V)> save(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
  ) => _eventRepository.save(events, latestVersionProvider);

  @override
  Stream<(E, V, EM)> saveWithMetadata(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
    CM metadata,
  ) => _eventRepository.saveWithMetadata(
    events,
    latestVersionProvider,
    metadata,
  );

  @override
  Stream<(E, V)> saveAtVersion(Stream<E> events, V? latestVersion) =>
      _eventRepository.saveAtVersion(events, latestVersion);

  @override
  Stream<(E, V, EM)> saveAtVersionWithMetadata(
    Stream<E> events,
    V? latestVersion,
    CM metadata,
  ) => _eventRepository.saveAtVersionWithMetadata(
    events,
    latestVersion,
    metadata,
  );

  @override
  Stream<(E, V)> handleOptimistically(C command) async* {
    final eventStream = fetchEvents(command);

    final eventPairs = await eventStream.toList();
    final currentEvents = Stream<E>.fromIterable(
      eventPairs.map((eventAndVersion) => eventAndVersion.$1),
    );

    final latestVersion = eventPairs.isEmpty
        ? null
        : latestVersionProvider(eventPairs.last.$1);

    final newEvents = computeNewEvents(currentEvents, command);
    yield* saveAtVersion(newEvents, latestVersion);
  }
}

final class _EventSourcingLockingOrchestratingAggregate<C, S, E, V, CM, EM>
    with EventOrchestratingComputation<C, S, E>
    implements EventSourcingLockingOrchestratingAggregate<C, S, E, V, CM, EM> {
  _EventSourcingLockingOrchestratingAggregate({
    required DeciderContract<C, S, E> decider,
    required EventLockingRepository<C, E, V, CM, EM> eventRepository,
    required SagaContract<E, C> saga,
  }) : _decider = decider,
       _eventRepository = eventRepository,
       _saga = saga;

  final DeciderContract<C, S, E> _decider;
  final EventLockingRepository<C, E, V, CM, EM> _eventRepository;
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
  Stream<(E, V)> fetchEvents(C command) =>
      _eventRepository.fetchEvents(command);

  @override
  Stream<(E, V, EM)> fetchEventsWithMetadata(C command) =>
      _eventRepository.fetchEventsWithMetadata(command);

  @override
  LatestVersionProvider<E, V> get latestVersionProvider =>
      _eventRepository.latestVersionProvider;

  @override
  Stream<(E, V)> save(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
  ) => _eventRepository.save(events, latestVersionProvider);

  @override
  Stream<(E, V, EM)> saveWithMetadata(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
    CM metadata,
  ) => _eventRepository.saveWithMetadata(
    events,
    latestVersionProvider,
    metadata,
  );

  @override
  Stream<(E, V)> saveAtVersion(Stream<E> events, V? latestVersion) =>
      _eventRepository.saveAtVersion(events, latestVersion);

  @override
  Stream<(E, V, EM)> saveAtVersionWithMetadata(
    Stream<E> events,
    V? latestVersion,
    CM metadata,
  ) => _eventRepository.saveAtVersionWithMetadata(
    events,
    latestVersion,
    metadata,
  );

  @override
  Stream<(E, V)> handleOptimistically(C command) async* {
    final eventPairs = await fetchEvents(command).toList();
    final currentEvents = Stream<E>.fromIterable(
      eventPairs.map((eventAndVersion) => eventAndVersion.$1),
    );
    final latestVersion = eventPairs.isEmpty ? null : eventPairs.last.$2;
    final newEvents = computeNewEventsByOrchestrating(
      currentEvents,
      command,
      (nextCommand) =>
          fetchEvents(nextCommand).map((eventAndVersion) => eventAndVersion.$1),
    );

    yield* saveAtVersion(newEvents, latestVersion);
  }
}
