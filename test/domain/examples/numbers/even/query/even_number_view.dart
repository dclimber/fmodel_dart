import 'package:fmodel/fmodel.dart';
import '../../api/api.dart';

final evenNumberView = View<EvenNumberState, EvenNumberEvent?>(
  initialState: EvenNumberState(
    StateDescription('Initial state'),
    NumberValue(0),
  ),
  evolve: (EvenNumberState state, EvenNumberEvent? event) {
    switch (event) {
      case EvenNumberAdded():
        return EvenNumberState(
          state.description + event.description,
          state.value + event.value,
        );
      case EvenNumberSubtracted():
        return EvenNumberState(
          state.description - event.description,
          state.value - event.value,
        );
      case null:
        return state;
    }
  },
);
