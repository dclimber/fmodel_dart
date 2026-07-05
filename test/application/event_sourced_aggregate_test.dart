import 'package:test/test.dart';
import 'package:fmodel/fmodel.dart';
import 'examples/domain/number_saga.dart';
import 'examples/numbers/even/command/even_number_locking_repository.dart';
import 'examples/numbers/even/command/even_number_repository.dart';
import 'examples/numbers/number_locking_repository.dart';
import 'examples/numbers/number_repository.dart';
import 'support/decider_test_event_sourced_dsl.dart';
import '../domain/examples/numbers/numbers.dart';

void main() {
  final evenNumberRepository = EvenNumberEventRepository();
  final evenNumberLockingRepository = EvenNumberLockingRepository();
  final numberLockingRepository = NumberLockingEventRepository();
  final numberRepository = NumberEventRepository();
  final combinedDecider =
      DeciderCombineExt<
            EvenNumberCommand?,
            EvenNumberState,
            EvenNumberEvent?,
            NumberCommand?,
            NumberEvent?
          >(evenNumberDecider)
          .combine<OddNumberCommand?, OddNumberState, OddNumberEvent?>(
            oddNumberDecider,
          );

  test("Event-sourced aggregate - add even number", () async {
    await evenNumberDecider
        .givenEventRepository(evenNumberRepository)
        .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
        .thenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))]);
  });

  test("Event-sourced aggregate - add even number"
      " - exception (large number > 1000)", () async {
    evenNumberRepository.deleteAll();

    await expectLater(
      () => evenNumberDecider
          .givenEventRepository(evenNumberRepository)
          .whenCommand(
            AddEvenNumber(StateDescription("2000"), NumberValue(2000)),
          )
          .thenEvents([
            EvenNumberAdded(StateDescription("2000"), NumberValue(2000)),
          ]),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test("Event-sourced locking aggregate - add even number", () async {
    evenNumberLockingRepository.deleteAll();

    await evenNumberDecider
        .givenEventLockingRepository(evenNumberLockingRepository)
        .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
        .thenEventPairs([
          (EvenNumberAdded(StateDescription("2"), NumberValue(2)), 1),
        ]);
  });

  test("Combined Event-sourced aggregate - add even number", () async {
    numberRepository.deleteAll();

    await combinedDecider
        .givenEventRepository(numberRepository)
        .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
        .thenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))]);
  });

  test(
    "Combined Event-sourced orchestrating aggregate - add even number",
    () async {
      final numberSagaInstance = numberSaga();
      numberRepository.deleteAll();

      await combinedDecider
          .givenSagaAndEventRepository(numberSagaInstance, numberRepository)
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenEvents([
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
            OddNumberAdded(StateDescription("1"), NumberValue(1)),
          ]);
    },
  );

  test(
    "Combined Event-sourced locking orchestrating aggregate - add even number",
    () async {
      final numberSagaInstance = numberSaga();
      numberLockingRepository.deleteAll();

      await combinedDecider
          .givenSagaAndEventLockingRepository(
            numberSagaInstance,
            numberLockingRepository,
          )
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenEventPairs([
            (EvenNumberAdded(StateDescription("2"), NumberValue(2)), 1),
            (OddNumberAdded(StateDescription("1"), NumberValue(1)), 2),
          ]);
    },
  );
}
