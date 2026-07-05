import 'package:test/test.dart';
import 'package:fmodel/fmodel.dart';

import 'examples/numbers/api/api.dart';
import 'examples/numbers/even/query/even_number_view.dart';
import 'examples/numbers/odd/query/odd_number_view.dart';
import 'support/view_test_dsl.dart';

void main() {
  group("View tests:", () {
    test("Even view exposes initial state", () {
      expect(
        evenNumberView.initialState,
        EvenNumberState(StateDescription("Initial state"), NumberValue(0)),
      );
    });

    test("Even view ignores null events", () {
      evenNumberView
          .givenEvents([null])
          .thenState(
            EvenNumberState(StateDescription("Initial state"), NumberValue(0)),
          );
    });

    test("Even number added", () {
      evenNumberView
          .givenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 2"),
              NumberValue(2),
            ),
          );
    });

    test("Even numberS added", () {
      evenNumberView
          .givenEvents([
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
            EvenNumberAdded(StateDescription("4"), NumberValue(4)),
          ])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 2 + 4"),
              NumberValue(6),
            ),
          );
    });

    test("Even number subtracted", () {
      evenNumberView
          .givenEvents([
            EvenNumberSubtracted(StateDescription("2"), NumberValue(2)),
          ])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state - 2"),
              NumberValue(-2),
            ),
          );
    });

    test("Even numberS subtracted", () {
      evenNumberView
          .givenEvents([
            EvenNumberAdded(StateDescription("6"), NumberValue(6)),
            EvenNumberSubtracted(StateDescription("4"), NumberValue(4)),
          ])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 6 - 4"),
              NumberValue(2),
            ),
          );
    });

    test("Odd number added", () {
      oddNumberView
          .givenEvents([OddNumberAdded(StateDescription("1"), NumberValue(1))])
          .thenState(
            OddNumberState(
              StateDescription("Initial state + 1"),
              NumberValue(1),
            ),
          );
    });

    test("Even numberS added", () {
      oddNumberView
          .givenEvents([
            OddNumberAdded(StateDescription("3"), NumberValue(3)),
            OddNumberAdded(StateDescription("5"), NumberValue(5)),
          ])
          .thenState(
            OddNumberState(
              StateDescription("Initial state + 3 + 5"),
              NumberValue(8),
            ),
          );
    });

    test("Odd number subtracted", () {
      oddNumberView
          .givenEvents([
            OddNumberSubtracted(StateDescription("1"), NumberValue(1)),
          ])
          .thenState(
            OddNumberState(
              StateDescription("Initial state - 1"),
              NumberValue(-1),
            ),
          );
    });

    test("Odd numberS subtracted", () {
      oddNumberView
          .givenEvents([
            OddNumberAdded(StateDescription("5"), NumberValue(5)),
            OddNumberSubtracted(StateDescription("1"), NumberValue(1)),
          ])
          .thenState(
            OddNumberState(
              StateDescription("Initial state + 5 - 1"),
              NumberValue(4),
            ),
          );
    });

    test("Odd view ignores null events", () {
      oddNumberView
          .givenEvents([null])
          .thenState(
            OddNumberState(StateDescription("Initial state"), NumberValue(0)),
          );
    });
  });

  group("Mapped View tests:", () {
    test("left map on Event - even numbers mixed", () {
      final mappedEvenView = evenNumberView.mapLeftOnEvent<int>(
        (number) => number >= 0
            ? EvenNumberAdded(StateDescription("$number"), NumberValue(number))
            : EvenNumberSubtracted(
                StateDescription("${-number}"),
                NumberValue(-number),
              ),
      );

      mappedEvenView
          .givenEvents([6, -2, 4])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 6 - 2 + 4"),
              NumberValue(8),
            ),
          );
    });

    test("left map on Event - even numbers added", () {
      final mappedEvenView = evenNumberView.mapLeftOnEvent<int>(
        (number) => number >= 0
            ? EvenNumberAdded(StateDescription("$number"), NumberValue(number))
            : EvenNumberSubtracted(
                StateDescription("${-number}"),
                NumberValue(-number),
              ),
      );

      mappedEvenView
          .givenEvents([2, 4])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 2 + 4"),
              NumberValue(6),
            ),
          );
    });

    test("left map on Event - odd numbers added", () {
      final mappedOddView = oddNumberView.mapLeftOnEvent<int>(
        (number) => number >= 0
            ? OddNumberAdded(StateDescription("$number"), NumberValue(number))
            : OddNumberSubtracted(
                StateDescription("${-number}"),
                NumberValue(-number),
              ),
      );

      mappedOddView
          .givenEvents([3, 5])
          .thenState(
            OddNumberState(
              StateDescription("Initial state + 3 + 5"),
              NumberValue(8),
            ),
          );
    });

    test("left map on Event - even numbers subtracted", () {
      final mappedEvenView = evenNumberView.mapLeftOnEvent<int>(
        (number) => number >= 0
            ? EvenNumberAdded(StateDescription("$number"), NumberValue(number))
            : EvenNumberSubtracted(
                StateDescription("${-number}"),
                NumberValue(-number),
              ),
      );

      mappedEvenView
          .givenEvents([-2, -4])
          .thenState(
            EvenNumberState(
              StateDescription("Initial state - 2 - 4"),
              NumberValue(-6),
            ),
          );
    });

    test("left map on Event - odd numbers subtracted", () {
      final mappedOddView = oddNumberView.mapLeftOnEvent<int>(
        (number) => number >= 0
            ? OddNumberAdded(StateDescription("$number"), NumberValue(number))
            : OddNumberSubtracted(
                StateDescription("${-number}"),
                NumberValue(-number),
              ),
      );

      mappedOddView
          .givenEvents([-1, -3])
          .thenState(
            OddNumberState(
              StateDescription("Initial state - 1 - 3"),
              NumberValue(-4),
            ),
          );
    });

    test("dimap on State - even numbers added", () {
      final mappedEvenView = evenNumberView.dimapOnState<int>(
        fr: (number) =>
            EvenNumberState(StateDescription("$number"), NumberValue(number)),
        fl: (state) => state.value.value,
      );

      mappedEvenView
          .givenEvents([
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
            EvenNumberAdded(StateDescription("4"), NumberValue(4)),
          ])
          .thenState(6);
    });

    test("dimap on State - odd numbers added", () {
      final mappedOddView = oddNumberView.dimapOnState<int>(
        fr: (number) =>
            OddNumberState(StateDescription("$number"), NumberValue(number)),
        fl: (state) => state.value.value,
      );

      mappedOddView
          .givenEvents([
            OddNumberAdded(StateDescription("3"), NumberValue(3)),
            OddNumberAdded(StateDescription("5"), NumberValue(5)),
          ])
          .thenState(8);
    });

    test("dimap on State - even numbers subtracted", () {
      final mappedEvenView = evenNumberView.dimapOnState<int>(
        fr: (number) =>
            EvenNumberState(StateDescription("$number"), NumberValue(number)),
        fl: (state) => state.value.value,
      );

      mappedEvenView
          .givenEvents([
            EvenNumberSubtracted(StateDescription("2"), NumberValue(2)),
            EvenNumberSubtracted(StateDescription("4"), NumberValue(4)),
          ])
          .thenState(-6);
    });

    test("dimap on State - odd numbers subtracted", () {
      final mappedOddView = oddNumberView.dimapOnState<int>(
        fr: (number) =>
            OddNumberState(StateDescription("$number"), NumberValue(number)),
        fl: (state) => state.value.value,
      );

      mappedOddView
          .givenEvents([
            OddNumberSubtracted(StateDescription("1"), NumberValue(1)),
            OddNumberSubtracted(StateDescription("3"), NumberValue(3)),
          ])
          .thenState(-4);
    });

    test("combine Views - even and odd numbers added", () {
      final combinedView =
          ViewCombineExt<
                EvenNumberState,
                EvenNumberEvent?,
                NumberState,
                NumberEvent?
              >(evenNumberView)
              .combine<OddNumberState, OddNumberEvent?>(oddNumberView);

      combinedView
          .givenEvents([
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
            OddNumberAdded(StateDescription("3"), NumberValue(3)),
            EvenNumberAdded(StateDescription("4"), NumberValue(4)),
          ])
          .thenState((
            EvenNumberState(
              StateDescription("Initial state + 2 + 4"),
              NumberValue(6),
            ),
            OddNumberState(
              StateDescription("Initial state + 3"),
              NumberValue(3),
            ),
          ));
    });

    test("combine Views - even and odd numbers subtracted", () {
      final combinedView =
          ViewCombineExt<
                EvenNumberState,
                EvenNumberEvent?,
                NumberState,
                NumberEvent?
              >(evenNumberView)
              .combine<OddNumberState, OddNumberEvent?>(oddNumberView);

      combinedView
          .givenEvents([
            EvenNumberAdded(StateDescription("6"), NumberValue(6)),
            OddNumberAdded(StateDescription("5"), NumberValue(5)),
            EvenNumberSubtracted(StateDescription("2"), NumberValue(2)),
            OddNumberSubtracted(StateDescription("3"), NumberValue(3)),
          ])
          .thenState((
            EvenNumberState(
              StateDescription("Initial state + 6 - 2"),
              NumberValue(4),
            ),
            OddNumberState(
              StateDescription("Initial state + 5 - 3"),
              NumberValue(2),
            ),
          ));
    });

    test("combine Views keeps state unchanged for null events", () {
      final combinedView =
          ViewCombineExt<
                EvenNumberState,
                EvenNumberEvent?,
                NumberState,
                NumberEvent?
              >(evenNumberView)
              .combine<OddNumberState, OddNumberEvent?>(oddNumberView);

      combinedView
          .givenEvents([
            EvenNumberAdded(StateDescription("2"), NumberValue(2)),
            null,
            OddNumberAdded(StateDescription("3"), NumberValue(3)),
            null,
          ])
          .thenState((
            EvenNumberState(
              StateDescription("Initial state + 2"),
              NumberValue(2),
            ),
            OddNumberState(
              StateDescription("Initial state + 3"),
              NumberValue(3),
            ),
          ));
    });
  });
}
