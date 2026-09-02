import 'package:fmodel/fmodel.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple event store ;) It is initially empty.
List<(EvenNumberEvent, int)> _evenNumberEventStorage =
    <(EvenNumberEvent, int)>[];

final class EvenNumberLockingRepository
    with
        EventLockingRepositoryDefaults<
          EvenNumberCommand?,
          EvenNumberEvent?,
          int
        >
    implements
        EventLockingRepository<
          EvenNumberCommand?,
          EvenNumberEvent?,
          int,
          NoMetadata,
          NoMetadata
        > {
  @override
  Stream<(EvenNumberEvent?, int)> fetchEvents(EvenNumberCommand? command) {
    return Stream<(EvenNumberEvent?, int)>.fromIterable(
      _evenNumberEventStorage,
    );
  }

  @override
  LatestVersionProvider<EvenNumberEvent?, int> get latestVersionProvider =>
      (_) => _evenNumberEventStorage.lastOrNull?.$2;

  @override
  Stream<(EvenNumberEvent?, int)> save(
    Stream<EvenNumberEvent?> events,
    LatestVersionProvider<EvenNumberEvent?, int> latestVersionProvider,
  ) async* {
    final bufferedEvents = await events.toList();
    yield* saveAtVersion(
      Stream<EvenNumberEvent?>.fromIterable(bufferedEvents),
      latestVersionProvider(bufferedEvents.firstOrNull),
    );
  }

  @override
  Stream<(EvenNumberEvent?, int)> saveAtVersion(
    Stream<EvenNumberEvent?> events,
    int? latestVersion,
  ) async* {
    final storedLatestVersion = _evenNumberEventStorage.lastOrNull?.$2;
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
      _evenNumberEventStorage = [..._evenNumberEventStorage, result];
      latestVersion = result.$2;
      yield result;
    }
  }

  void deleteAll() {
    _evenNumberEventStorage = <(EvenNumberEvent, int)>[];
  }
}
