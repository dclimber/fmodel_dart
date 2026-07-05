import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

void main() {
  group('Application metadata propagation', () {
    test(
      'state-stored aggregate forwards metadata to repository save',
      () async {
        final repository = _IntStateRepository();
        final aggregate = createStateStoredAggregate(
          decider: Decider<_IncrementCommand, int, _Incremented>(
            initialState: 0,
            decide: (command, state) async* {
              yield _Incremented(command.amount);
            },
            evolve: (state, event) => state + event.amount,
          ),
          stateRepository: repository,
        );

        final result = await aggregate.handleWithMetadata(
          const _IncrementCommand(2),
          const _CommandMetadata('c-1'),
        );

        expect(result.$1, 2);
        expect(result.$2, const _StateMetadata('c-1'));
        expect(repository.savedMetadata, const _CommandMetadata('c-1'));
      },
    );

    test('materialized view forwards metadata to repository save', () async {
      final repository = _IntViewRepository();
      final materializedView = createMaterializedView(
        view: View<int, _Incremented>(
          initialState: 0,
          evolve: (state, event) => state + event.amount,
        ),
        viewStateRepository: repository,
      );

      final result = await materializedView.handleWithMetadata(
        const _Incremented(3),
        const _EventMetadata('t-1'),
      );

      expect(result.$1, 3);
      expect(result.$2, const _EventMetadata('t-1'));
      expect(repository.savedMetadata, const _EventMetadata('t-1'));
    });
  });
}

final class _IncrementCommand {
  const _IncrementCommand(this.amount);

  final int amount;
}

final class _Incremented {
  const _Incremented(this.amount);

  final int amount;
}

final class _CommandMetadata {
  const _CommandMetadata(this.correlationId);

  final String correlationId;

  @override
  bool operator ==(Object other) =>
      other is _CommandMetadata && other.correlationId == correlationId;

  @override
  int get hashCode => correlationId.hashCode;
}

final class _StateMetadata {
  const _StateMetadata(this.correlationId);

  final String correlationId;

  @override
  bool operator ==(Object other) =>
      other is _StateMetadata && other.correlationId == correlationId;

  @override
  int get hashCode => correlationId.hashCode;
}

final class _EventMetadata {
  const _EventMetadata(this.traceId);

  final String traceId;

  @override
  bool operator ==(Object other) =>
      other is _EventMetadata && other.traceId == traceId;

  @override
  int get hashCode => traceId.hashCode;
}

final class _IntStateRepository
    implements
        StateRepository<
          _IncrementCommand,
          int,
          _CommandMetadata,
          _StateMetadata
        > {
  _CommandMetadata? savedMetadata;

  @override
  Future<int?> fetchState(_IncrementCommand command) async => 0;

  @override
  Future<(int?, _StateMetadata)> fetchStateWithMetadata(
    _IncrementCommand command,
  ) async => (0, const _StateMetadata('fetch'));

  @override
  Future<int> save(int state) async => state;

  @override
  Future<(int, _StateMetadata)> saveWithMetadata(
    int state,
    _CommandMetadata metadata,
  ) async {
    savedMetadata = metadata;
    return (state, _StateMetadata(metadata.correlationId));
  }
}

final class _IntViewRepository
    implements ViewStateRepository<_Incremented, int, _EventMetadata> {
  _EventMetadata? savedMetadata;

  @override
  Future<int?> fetchState(_Incremented event) async => 0;

  @override
  Future<(int?, _EventMetadata)> fetchStateWithMetadata(
    _Incremented event,
  ) async => (0, const _EventMetadata('fetch'));

  @override
  Future<int> save(int state) async => state;

  @override
  Future<(int, _EventMetadata)> saveWithMetadata(
    int state,
    _EventMetadata metadata,
  ) async {
    savedMetadata = metadata;
    return (state, metadata);
  }
}
