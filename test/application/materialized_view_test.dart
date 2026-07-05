import 'package:test/test.dart';
import 'package:fmodel/fmodel.dart';
import '../domain/examples/numbers/odd/query/odd_number_view.dart';
import 'examples/numbers/number_view_repository.dart';
import 'examples/numbers/even/query/even_number_locking_view_repository.dart';
import 'examples/numbers/even/query/even_number_locking_deduplication_view_repository.dart';
import 'examples/numbers/even/query/even_number_view_repository.dart';
import 'support/view_test_dsl.dart';
import '../domain/examples/numbers/even/query/even_number_view.dart';
import '../domain/examples/numbers/api/api.dart';

void main() {
  final evenNumberViewRepository = EvenNumberViewRepository();
  final evenNumberLockingViewRepository = EvenNumberLockingViewRepository();
  final evenNumberLockingDeduplicationViewRepository =
      EvenNumberLockingDeduplicationViewRepository();
  final combinedView = View<(EvenNumberState?, OddNumberState?), NumberEvent?>(
    initialState: (null, null),
    evolve: (state, event) {
      switch (event) {
        case EvenNumberEvent():
          final evenState =
              state.$1 ??
              EvenNumberState(StateDescription("0"), NumberValue(0));
          return (evenNumberView.evolve(evenState, event), state.$2);
        case OddNumberEvent():
          final oddState =
              state.$2 ?? OddNumberState(StateDescription("0"), NumberValue(0));
          return (state.$1, oddNumberView.evolve(oddState, event));
        case null:
          return state;
      }
      throw UnsupportedError('Unsupported number event: $event');
    },
  );
  final numberViewRepository = NumberViewRepository();

  test("Materialized View even number added", () async {
    await evenNumberView
        .givenStateRepository(evenNumberViewRepository)
        .whenEvent(EvenNumberAdded(StateDescription("2"), NumberValue(2)))
        .thenState(
          EvenNumberState(
            StateDescription("Initial state + 2"),
            NumberValue(2),
          ),
        );
  });

  test("Locking Materialized view - even number added", () async {
    await evenNumberView
        .givenStateLockingRepository(evenNumberLockingViewRepository)
        .whenEvent(EvenNumberAdded(StateDescription("2"), NumberValue(2)))
        .thenStateAndVersion((
          EvenNumberState(StateDescription("0 + 2"), NumberValue(2)),
          1,
        ));
  });

  test("Locking Deduplication Materialized view - even number added", () async {
    await evenNumberView
        .givenStateLockingDeduplicationRepository(
          evenNumberLockingDeduplicationViewRepository,
        )
        .whenEventAndVersion(
          EvenNumberAdded(StateDescription("2"), NumberValue(2)),
          1,
        )
        .thenStateAndVersion((
          EvenNumberState(StateDescription("0 + 2"), NumberValue(2)),
          1,
        ));
  });

  test("Combined Materialized view - odd number added", () async {
    numberViewRepository.deleteAll();
    await combinedView
        .givenStateRepository(numberViewRepository)
        .whenEvent(OddNumberAdded(StateDescription("3"), NumberValue(3)))
        .thenState((
          null,
          OddNumberState(StateDescription("0 + 3"), NumberValue(3)),
        ));
  });
  test("Combined Materialized view - even number added", () async {
    numberViewRepository.deleteAll();
    await combinedView
        .givenStateRepository(numberViewRepository)
        .whenEvent(EvenNumberAdded(StateDescription("4"), NumberValue(4)))
        .thenState((
          EvenNumberState(StateDescription("0 + 4"), NumberValue(4)),
          null,
        ));
  });
}
