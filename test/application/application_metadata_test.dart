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

        final result = await aggregate.handleWithMetaData(
          const _IncrementCommand(2),
          const _CommandMetaData('c-1'),
        );

        expect(result.$1, 2);
        expect(result.$2, const _StateMetaData('c-1'));
        expect(repository.savedMetaData, const _CommandMetaData('c-1'));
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

      final result = await materializedView.handleWithMetaData(
        const _Incremented(3),
        const _EventMetaData('t-1'),
      );

      expect(result.$1, 3);
      expect(result.$2, const _EventMetaData('t-1'));
      expect(repository.savedMetaData, const _EventMetaData('t-1'));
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

final class _CommandMetaData {
  const _CommandMetaData(this.correlationId);

  final String correlationId;

  @override
  bool operator ==(Object other) =>
      other is _CommandMetaData && other.correlationId == correlationId;

  @override
  int get hashCode => correlationId.hashCode;
}

final class _StateMetaData {
  const _StateMetaData(this.correlationId);

  final String correlationId;

  @override
  bool operator ==(Object other) =>
      other is _StateMetaData && other.correlationId == correlationId;

  @override
  int get hashCode => correlationId.hashCode;
}

final class _EventMetaData {
  const _EventMetaData(this.traceId);

  final String traceId;

  @override
  bool operator ==(Object other) =>
      other is _EventMetaData && other.traceId == traceId;

  @override
  int get hashCode => traceId.hashCode;
}

final class _IntStateRepository
    implements
        StateRepository<
          _IncrementCommand,
          int,
          _CommandMetaData,
          _StateMetaData
        > {
  _CommandMetaData? savedMetaData;

  @override
  Future<int?> fetchState(_IncrementCommand command) async => 0;

  @override
  Future<(int?, _StateMetaData)> fetchStateWithMetaData(
    _IncrementCommand command,
  ) async => (0, const _StateMetaData('fetch'));

  @override
  Future<int> save(int state) async => state;

  @override
  Future<(int, _StateMetaData)> saveWithMetaData(
    int state,
    _CommandMetaData metaData,
  ) async {
    savedMetaData = metaData;
    return (state, _StateMetaData(metaData.correlationId));
  }
}

final class _IntViewRepository
    implements ViewStateRepository<_Incremented, int, _EventMetaData> {
  _EventMetaData? savedMetaData;

  @override
  Future<int?> fetchState(_Incremented event) async => 0;

  @override
  Future<(int?, _EventMetaData)> fetchStateWithMetaData(
    _Incremented event,
  ) async => (0, const _EventMetaData('fetch'));

  @override
  Future<int> save(int state) async => state;

  @override
  Future<(int, _EventMetaData)> saveWithMetaData(
    int state,
    _EventMetaData metaData,
  ) async {
    savedMetaData = metaData;
    return (state, metaData);
  }
}
