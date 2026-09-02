import 'package:test/test.dart';
import 'package:fmodel/fmodel.dart';

import 'examples/numbers/api/api.dart';
import 'examples/numbers/number_saga.dart';
import 'support/saga_test_dsl.dart';

void main() {
  final evenSaga = evenNumberSaga();
  final oddSaga = oddNumberSaga();
  final numberSagaInstance = numberSaga();

  group("Saga tests:", () {
    test("Even number added", () {
      evenSaga
          .whenActionResult(
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
          )
          .expectActions([AddOddNumber(StateDescription("1"), NumberValue(1))]);
    });

    test("Even number subtracted", () {
      evenSaga
          .whenActionResult(
            EvenNumberSubtracted(StateDescription("4"), NumberValue(4)),
          )
          .expectActions([
            SubtractOddNumber(StateDescription("3"), NumberValue(3)),
          ]);
    });

    test("Null action result emits nothing", () {
      evenSaga.whenActionResult(null).expectActions(const []);
    });
  });

  group("Saga factory tests:", () {
    test("numberSaga reacts to odd subtraction", () {
      numberSagaInstance
          .whenActionResult(
            OddNumberSubtracted(StateDescription("5"), NumberValue(5)),
          )
          .expectActions([
            SubtractEvenNumber(StateDescription("6"), NumberValue(6)),
          ]);
    });
  });

  group("Combined Saga tests:", () {
    final combinedSaga = evenSaga
        .combine<
          OddNumberEvent,
          EvenNumberCommand,
          NumberEvent?,
          NumberCommand
        >(oddSaga);

    test("Even number added", () {
      combinedSaga
          .whenActionResult(
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
          )
          .expectActions([AddOddNumber(StateDescription("1"), NumberValue(1))]);
    });
    test("Odd number added", () {
      combinedSaga
          .whenActionResult(
            OddNumberAdded(StateDescription("1"), NumberValue(1)),
          )
          .expectActions([
            AddEvenNumber(StateDescription("2"), NumberValue(2)),
          ]);
    });

    test("Null action result emits nothing", () {
      combinedSaga.whenActionResult(null).expectActions(const []);
    });
  });

  group("Mapped Saga tests:", () {
    test("(mapLeftOnActionResult) - even number added", () {
      evenSaga
          .mapLeftOnActionResult<int>(
            (actionResult) => EvenNumberAdded(
              StateDescription("$actionResult"),
              NumberValue(actionResult),
            ),
          )
          .whenActionResult(2)
          .expectActions([AddOddNumber(StateDescription("1"), NumberValue(1))]);
    });

    test(
      "(mapLeftOnActionResult) keeps empty result for null mapper input",
      () {
        evenSaga
            .mapLeftOnActionResult<int?>(
              (actionResult) => actionResult == null
                  ? null
                  : EvenNumberAdded(
                      StateDescription("$actionResult"),
                      NumberValue(actionResult),
                    ),
            )
            .whenActionResult(null)
            .expectActions(const []);
      },
    );

    test("(mapOnAction) - even number added", () {
      evenSaga
          .mapOnAction<int>((action) => action.value.value)
          .whenActionResult(
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
          )
          .expectActions([1]);
    });

    test("(mapOnAction) - even number subtracted", () {
      evenSaga
          .mapOnAction<String>((action) => action.description.value)
          .whenActionResult(
            EvenNumberSubtracted(StateDescription("6"), NumberValue(6)),
          )
          .expectActions(["5"]);
    });
  });
}
