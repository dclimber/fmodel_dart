import 'package:fmodel/fmodel.dart';
import '../../api/api.dart';

final evenNumberDecider =
    Decider<EvenNumberCommand?, EvenNumberState, EvenNumberEvent?>(
      initialState: EvenNumberState(
        StateDescription('Initial state'),
        NumberValue(0),
      ),
      decide: (EvenNumberCommand? command, EvenNumberState state) async* {
        if (command != null && command.value.value > 1000) {
          throw UnsupportedError("Sorry");
        } else {
          switch (command) {
            case AddEvenNumber():
              yield EvenNumberAdded(
                command.description,
                command.value + state.value,
              );
            case SubtractEvenNumber():
              yield EvenNumberSubtracted(
                command.description,
                state.value - command.value,
              );
            case null:
              yield* const Stream<EvenNumberEvent>.empty();
          }
        }
      },
      evolve: (EvenNumberState state, EvenNumberEvent? event) {
        switch (event) {
          case EvenNumberAdded():
            return EvenNumberState(
              state.description + event.description,
              event.value,
            );
          case EvenNumberSubtracted():
            return EvenNumberState(
              state.description - event.description,
              event.value,
            );
          case null:
            return state;
        }
      },
    );
