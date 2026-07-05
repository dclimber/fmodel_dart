import 'package:fmodel/fmodel.dart';
import '../../api/api.dart';

final oddNumberDecider =
    Decider<OddNumberCommand?, OddNumberState, OddNumberEvent?>(
      initialState: OddNumberState(
        StateDescription('Initial state'),
        NumberValue(0),
      ),
      decide: (OddNumberCommand? command, OddNumberState state) async* {
        switch (command) {
          case AddOddNumber():
            yield OddNumberAdded(
              command.description,
              command.value + state.value,
            );
          case SubtractOddNumber():
            yield OddNumberSubtracted(
              command.description,
              state.value - command.value,
            );
          case null:
            yield* const Stream<OddNumberEvent>.empty();
        }
      },
      evolve: (OddNumberState state, OddNumberEvent? event) {
        switch (event) {
          case OddNumberAdded():
            return OddNumberState(
              state.description + event.description,
              event.value,
            );
          case OddNumberSubtracted():
            return OddNumberState(
              state.description - event.description,
              event.value,
            );
          case null:
            return state;
        }
      },
    );
