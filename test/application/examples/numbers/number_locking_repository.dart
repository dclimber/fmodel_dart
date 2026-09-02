import 'package:fmodel/fmodel.dart';

import '../../../domain/examples/numbers/api/api.dart';

List<(NumberEvent?, int)> _numberEventStorage = <(NumberEvent?, int)>[];

final class NumberLockingEventRepository
    with EventLockingRepositoryDefaults<NumberCommand?, NumberEvent?, int>
    implements
        EventLockingRepository<
          NumberCommand?,
          NumberEvent?,
          int,
          NoMetadata,
          NoMetadata
        > {
  @override
  Stream<(NumberEvent?, int)> fetchEvents(NumberCommand? command) {
    return Stream<(NumberEvent?, int)>.fromIterable(
      _numberEventStorage.where((eventAndVersion) {
        final event = eventAndVersion.$1;
        return event == null ||
            command == null ||
            event.runtimeType == command.runtimeType ||
            event is EvenNumberEvent && command is OddNumberCommand ||
            event is OddNumberEvent && command is EvenNumberCommand;
      }),
    );
  }

  @override
  LatestVersionProvider<NumberEvent?, int> get latestVersionProvider =>
      (_) => _numberEventStorage.lastOrNull?.$2;

  @override
  Stream<(NumberEvent?, int)> save(
    Stream<NumberEvent?> events,
    LatestVersionProvider<NumberEvent?, int> latestVersionProvider,
  ) async* {
    final bufferedEvents = await events.toList();
    yield* saveAtVersion(
      Stream<NumberEvent?>.fromIterable(bufferedEvents),
      latestVersionProvider(bufferedEvents.firstOrNull),
    );
  }

  @override
  Stream<(NumberEvent?, int)> saveAtVersion(
    Stream<NumberEvent?> events,
    int? latestVersion,
  ) async* {
    final storedLatestVersion = _numberEventStorage.lastOrNull?.$2;
    if (latestVersion != storedLatestVersion) {
      final message =
          'Expected event version $latestVersion, but found '
          '$storedLatestVersion.';
      throw StateError(message);
    }

    await for (final event in events) {
      if (event == null) {
        continue;
      }

      final result = (event, latestVersion != null ? latestVersion + 1 : 1);
      _numberEventStorage = [..._numberEventStorage, result];
      latestVersion = result.$2;
      yield result;
    }
  }

  void deleteAll() {
    _numberEventStorage = <(NumberEvent?, int)>[];
  }
}
