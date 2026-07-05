import 'package:fmodel/fmodel.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

final _numberFlow1 = Stream<EvenNumberEvent?>.fromIterable([
  EvenNumberAdded(StateDescription("Number 2"), NumberValue(2)),
  EvenNumberAdded(StateDescription("Number 4"), NumberValue(4)),
]);
final _numberFlow2 = Stream<EvenNumberEvent?>.fromIterable([
  EvenNumberAdded(StateDescription("Number 4"), NumberValue(4)),
  EvenNumberSubtracted(StateDescription("Number 2"), NumberValue(2)),
]);

final class EvenNumberEphemeralViewRepository
    implements EphemeralViewRepository<EvenNumberEvent?, int> {
  @override
  fetchEvents(int query) {
    switch (query) {
      case 1:
        return _numberFlow1;
      case 2:
        return _numberFlow2;
      default:
        return const Stream.empty();
    }
  }
}

EphemeralViewRepository<EvenNumberEvent?, int>
evenNumberEphemeralViewRepository() => EvenNumberEphemeralViewRepository();
