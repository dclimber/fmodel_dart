import 'package:fmodel/fmodel.dart';

import '../../../domain/examples/numbers/api/api.dart';

/// A very simple event store ;) It is initially empty.
List<NumberEvent?> _numberEventStorage = <NumberEvent?>[];

/// Number repository implementation.
///
/// Creates a number repository.
final class NumberEventRepository
    with EventRepositoryDefaults<NumberCommand?, NumberEvent?>
    implements
        EventRepository<NumberCommand?, NumberEvent?, NoMetadata, NoMetadata> {
  @override
  Stream<NumberEvent?> fetchEvents(NumberCommand? command) {
    return Stream<NumberEvent?>.fromIterable(_numberEventStorage);
  }

  @override
  Stream<NumberEvent?> save(Stream<NumberEvent?> events) async* {
    final newEvents = await events.toList();
    _numberEventStorage = [..._numberEventStorage, ...newEvents];
    yield* Stream<NumberEvent?>.fromIterable(newEvents);
  }

  /// Removes all stored events.
  void deleteAll() {
    _numberEventStorage = <NumberEvent?>[];
  }
}
