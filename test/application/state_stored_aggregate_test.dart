import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

import '../domain/examples/numbers/numbers.dart';
import 'examples/domain/number_saga.dart';
import 'examples/numbers/even/command/even_number_state_locking_repository.dart';
import 'examples/numbers/even/command/even_number_state_repository.dart';
import 'examples/numbers/number_state_repository.dart';
import 'support/decider_test_state_stored_dsl.dart';

void main() {
  final evenDecider = evenNumberDecider;
  final oddDecider = oddNumberDecider;
  final combinedDecider =
      DeciderCombineExt<
            EvenNumberCommand?,
            EvenNumberState,
            EvenNumberEvent?,
            NumberCommand?,
            NumberEvent?
          >(evenDecider)
          .combine<OddNumberCommand?, OddNumberState, OddNumberEvent?>(
            oddDecider,
          );

  final evenNumberStateRepository = EvenNumberStateRepository();
  final evenNumberLockingStateRepository = EvenNumberLockingStateRepository();
  final numberStateRepository = NumberStateRepository();
  final numberSagaInstance = numberSaga();

  test('State-stored aggregate - add even number', () async {
    evenNumberStateRepository.deleteAll();

    await evenDecider
        .givenStateRepository(evenNumberStateRepository)
        .whenCommand(AddEvenNumber(StateDescription('2'), NumberValue(2)))
        .thenState(EvenNumberState(StateDescription('0 + 2'), NumberValue(2)));
  });

  test('State-stored locking aggregate - add even number', () async {
    evenNumberLockingStateRepository.deleteAll();

    await evenDecider
        .givenStateLockingRepository(evenNumberLockingStateRepository)
        .whenCommand(AddEvenNumber(StateDescription('2'), NumberValue(2)))
        .thenStateAndVersion((
          EvenNumberState(StateDescription('0 + 2'), NumberValue(2)),
          1,
        ));
  });

  test('State-stored aggregate - add even number - exception'
      ' (large number > 1000)', () async {
    evenNumberStateRepository.deleteAll();

    await expectLater(
      () => evenDecider
          .givenStateRepository(evenNumberStateRepository)
          .whenCommand(
            AddEvenNumber(StateDescription('2000'), NumberValue(2000)),
          )
          .thenState(
            EvenNumberState(StateDescription('2000'), NumberValue(2000)),
          ),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test('Combined State-stored aggregate - add even number', () async {
    numberStateRepository.deleteAll();

    await combinedDecider
        .givenStateRepository(numberStateRepository)
        .whenCommand(AddEvenNumber(StateDescription('2'), NumberValue(2)))
        .thenState((
          EvenNumberState(StateDescription('0 + 2'), NumberValue(2)),
          OddNumberState(StateDescription('0'), NumberValue(0)),
        ));
  });

  test(
    'Orchestrated state-stored aggregate - add even and odd number',
    () async {
      numberStateRepository.deleteAll();

      await combinedDecider
          .givenSagaAndStateRepository(
            numberSagaInstance,
            numberStateRepository,
          )
          .whenCommand(AddEvenNumber(StateDescription('4'), NumberValue(4)))
          .thenState((
            EvenNumberState(StateDescription('0 + 4'), NumberValue(4)),
            OddNumberState(StateDescription('0 + 3'), NumberValue(3)),
          ));
    },
  );
}
