import 'package:fmodel/fmodel.dart';

import '../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;) It is initially empty.
EvenNumberState _numberStateStorage1 = EvenNumberState(
  StateDescription("0"),
  NumberValue(0),
);
OddNumberState _numberStateStorage2 = OddNumberState(
  StateDescription("0"),
  NumberValue(0),
);

/// Number state repository implementation.
final class NumberStateRepository
    with
        StateRepositoryDefaults<
          NumberCommand?,
          (EvenNumberState, OddNumberState)
        >
    implements
        StateRepository<
          NumberCommand?,
          (EvenNumberState, OddNumberState),
          NoMetaData,
          NoMetaData
        > {
  @override
  Future<(EvenNumberState, OddNumberState)> fetchState(
    NumberCommand? command,
  ) async {
    return (_numberStateStorage1, _numberStateStorage2);
  }

  @override
  Future<(EvenNumberState, OddNumberState)> save(
    (EvenNumberState, OddNumberState) state,
  ) async {
    _numberStateStorage1 = state.$1;
    _numberStateStorage2 = state.$2;
    return state;
  }

  void deleteAll() {
    _numberStateStorage1 = EvenNumberState(
      StateDescription("0"),
      NumberValue(0),
    );
    _numberStateStorage2 = OddNumberState(
      StateDescription("0"),
      NumberValue(0),
    );
  }
}
