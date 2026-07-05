import 'package:fmodel/fmodel.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple event store ;) It is initially empty.
List<EvenNumberEvent?> evenNumberEventStorage = <EvenNumberEvent?>[];

/// Even number repository implementation.
///
/// Creates an even number repository.
final class EvenNumberEventRepository
    with EventRepositoryDefaults<EvenNumberCommand?, EvenNumberEvent?>
    implements
        EventRepository<
          EvenNumberCommand?,
          EvenNumberEvent?,
          NoMetadata,
          NoMetadata
        > {
  @override
  Stream<EvenNumberEvent?> fetchEvents(EvenNumberCommand? command) {
    return Stream<EvenNumberEvent?>.fromIterable(evenNumberEventStorage);
  }

  @override
  Stream<EvenNumberEvent?> save(Stream<EvenNumberEvent?> events) async* {
    final newEvents = await events.toList();
    evenNumberEventStorage = [...evenNumberEventStorage, ...newEvents];
    yield* Stream<EvenNumberEvent?>.fromIterable(newEvents);
  }

  /// Removes all stored events.
  void deleteAll() {
    evenNumberEventStorage = <EvenNumberEvent?>[];
  }
}
