import 'package:fmodel/fmodel.dart';
import '../../api/api.dart';

final oddNumberView = View<OddNumberState, OddNumberEvent?>(
  initialState: OddNumberState(
    StateDescription('Initial state'),
    NumberValue(0),
  ),
  evolve: (OddNumberState state, OddNumberEvent? event) {
    switch (event) {
      case OddNumberAdded():
        return OddNumberState(
          state.description + event.description,
          state.value + event.value,
        );
      case OddNumberSubtracted():
        return OddNumberState(
          state.description - event.description,
          state.value - event.value,
        );
      case null:
        return state;
    }
  },
);
