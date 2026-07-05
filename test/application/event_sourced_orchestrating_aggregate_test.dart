import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

void main() {
  group('Event-sourced orchestrating aggregate', () {
    test(
      'follow-up commands see newly produced events in the same transaction',
      () async {
        final aggregate = createEventSourcingOrchestratingAggregate(
          decider: Decider<_CounterCommand, int, _CounterEvent>(
            initialState: 0,
            decide: (command, state) async* {
              yield _CounterEvent(state + command.amount);
            },
            evolve: (_, event) => event.total,
          ),
          eventRepository: _CounterEventRepository(),
          saga: Saga<_CounterEvent, _CounterCommand>(
            react: (event) async* {
              if (event.total == 4) {
                yield const _CounterCommand(1);
              }
            },
          ),
        );

        final resultingEvents = await aggregate
            .handle(const _CounterCommand(4))
            .toList();

        expect(resultingEvents, [
          const _CounterEvent(4),
          const _CounterEvent(5),
        ]);
      },
    );

    test(
      'locking orchestration persists accumulated versions in order',
      () async {
        final aggregate = createEventSourcingLockingOrchestratingAggregate(
          decider: Decider<_CounterCommand, int, _CounterEvent>(
            initialState: 0,
            decide: (command, state) async* {
              yield _CounterEvent(state + command.amount);
            },
            evolve: (_, event) => event.total,
          ),
          eventRepository: _CounterLockingEventRepository(),
          saga: Saga<_CounterEvent, _CounterCommand>(
            react: (event) async* {
              if (event.total == 4) {
                yield const _CounterCommand(1);
              }
            },
          ),
        );

        final resultingEvents = await aggregate
            .handleOptimistically(const _CounterCommand(4))
            .toList();

        expect(resultingEvents, [
          (const _CounterEvent(4), 1),
          (const _CounterEvent(5), 2),
        ]);
      },
    );
  });
}

final class _CounterCommand {
  const _CounterCommand(this.amount);

  final int amount;
}

final class _CounterEvent {
  const _CounterEvent(this.total);

  final int total;

  @override
  bool operator ==(Object other) =>
      other is _CounterEvent && other.total == total;

  @override
  int get hashCode => total.hashCode;
}

final class _CounterEventRepository
    with EventRepositoryDefaults<_CounterCommand, _CounterEvent>
    implements
        EventRepository<
          _CounterCommand,
          _CounterEvent,
          NoMetaData,
          NoMetaData
        > {
  @override
  Stream<_CounterEvent> fetchEvents(_CounterCommand command) =>
      const Stream.empty();

  @override
  Stream<_CounterEvent> save(Stream<_CounterEvent> events) => events;
}

final class _CounterLockingEventRepository
    with EventLockingRepositoryDefaults<_CounterCommand, _CounterEvent, int>
    implements
        EventLockingRepository<
          _CounterCommand,
          _CounterEvent,
          int,
          NoMetaData,
          NoMetaData
        > {
  @override
  Stream<(_CounterEvent, int)> fetchEvents(_CounterCommand command) =>
      const Stream.empty();

  @override
  LatestVersionProvider<_CounterEvent, int> get latestVersionProvider =>
      (_) => 0;

  @override
  Stream<(_CounterEvent, int)> save(
    Stream<_CounterEvent> events,
    LatestVersionProvider<_CounterEvent, int> latestVersionProvider,
  ) async* {
    final bufferedEvents = await events.toList();
    yield* saveAtVersion(
      Stream<_CounterEvent>.fromIterable(bufferedEvents),
      latestVersionProvider(bufferedEvents.first),
    );
  }

  @override
  Stream<(_CounterEvent, int)> saveAtVersion(
    Stream<_CounterEvent> events,
    int? latestVersion,
  ) async* {
    var nextVersion = latestVersion ?? 0;
    await for (final event in events) {
      nextVersion += 1;
      yield (event, nextVersion);
    }
  }
}
