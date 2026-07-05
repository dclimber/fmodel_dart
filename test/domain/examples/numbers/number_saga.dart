import 'package:fmodel/fmodel.dart';

import 'api/api.dart';

/// Very simple Number saga, just for fun ;)
///
/// It reacts on action results of any event (Even or Odd) and issues a
/// command/action (Odd or Even).
///
/// For example, if `EvenNumberAdded` happened with value `4`, a new command of
/// type `AddOddNumber` is emitted with value `4 - 1 = 3`.
///
/// NOTE: Saga DSL is used to create the Saga.
///
/// Ported to Dart by GitHub user `@dclimber`, based on the original Kotlin
/// design by Ivan Dugalic (`@idugalic`).
Saga<NumberEvent, NumberCommand> numberSaga() =>
    saga<NumberEvent, NumberCommand>((numberEvent) async* {
      switch (numberEvent) {
        case EvenNumberAdded():
          final next = numberEvent.value.value - 1;
          yield AddOddNumber(StateDescription("$next"), NumberValue(next));
        case EvenNumberSubtracted():
          final next = numberEvent.value.value - 1;
          yield SubtractOddNumber(StateDescription("$next"), NumberValue(next));
        case OddNumberAdded():
          final next = numberEvent.value.value + 1;
          yield AddEvenNumber(StateDescription("$next"), NumberValue(next));
        case OddNumberSubtracted():
          final next = numberEvent.value.value + 1;
          yield SubtractEvenNumber(
            StateDescription("$next"),
            NumberValue(next),
          );
      }
    });

/// Even number saga.
///
/// It reacts on action results of type [EvenNumberEvent] and issues
/// command/actions of type [OddNumberCommand].
///
/// NOTE: Saga DSL is NOT used to create the Saga here; the primary constructor
/// is used instead.
Saga<EvenNumberEvent?, OddNumberCommand> evenNumberSaga() =>
    Saga<EvenNumberEvent?, OddNumberCommand>(
      react: (numberEvent) async* {
        switch (numberEvent) {
          case EvenNumberAdded():
            final next = numberEvent.value.value - 1;
            yield AddOddNumber(StateDescription("$next"), NumberValue(next));
          case EvenNumberSubtracted():
            final next = numberEvent.value.value - 1;
            yield SubtractOddNumber(
              StateDescription("$next"),
              NumberValue(next),
            );
          case null:
            break;
        }
      },
    );

/// Odd number saga.
///
/// It reacts on action results of type [OddNumberEvent] and issues
/// command/actions of type [EvenNumberCommand].
Saga<OddNumberEvent?, EvenNumberCommand> oddNumberSaga() =>
    Saga<OddNumberEvent?, EvenNumberCommand>(
      react: (numberEvent) async* {
        switch (numberEvent) {
          case OddNumberAdded():
            final next = numberEvent.value.value + 1;
            yield AddEvenNumber(StateDescription("$next"), NumberValue(next));
          case OddNumberSubtracted():
            final next = numberEvent.value.value + 1;
            yield SubtractEvenNumber(
              StateDescription("$next"),
              NumberValue(next),
            );
          case null:
            break;
        }
      },
    );
