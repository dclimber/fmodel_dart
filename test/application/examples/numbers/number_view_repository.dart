import 'package:fmodel/fmodel.dart';

import '../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;) It is initially non-empty.
EvenNumberState? numberStateStorage1 = EvenNumberState(
  StateDescription("0"),
  NumberValue(0),
);
OddNumberState? numberStateStorage2 = OddNumberState(
  StateDescription("0"),
  NumberValue(0),
);

/// Number state repository implementation.
final class NumberViewRepository
    with
        ViewStateRepositoryDefaults<
          NumberEvent?,
          (EvenNumberState?, OddNumberState?)
        >
    implements
        ViewStateRepository<
          NumberEvent?,
          (EvenNumberState?, OddNumberState?),
          NoMetaData
        > {
  @override
  Future<(EvenNumberState?, OddNumberState?)> fetchState(
    NumberEvent? event,
  ) async {
    switch (event) {
      case EvenNumberEvent():
        return (numberStateStorage1, null);
      case OddNumberEvent():
        return (null, numberStateStorage2);
      case null:
        throw UnsupportedError('fetching state failed');
    }
    throw UnsupportedError('Unsupported number event: $event');
  }

  @override
  Future<(EvenNumberState?, OddNumberState?)> save(
    (EvenNumberState?, OddNumberState?) state,
  ) async {
    if (state.$1 != null) {
      numberStateStorage1 = state.$1;
    } else if (state.$2 != null) {
      numberStateStorage2 = state.$2;
    }
    return state;
  }

  void deleteAll() {
    numberStateStorage1 = EvenNumberState(
      StateDescription("0"),
      NumberValue(0),
    );
    numberStateStorage2 = OddNumberState(StateDescription("0"), NumberValue(0));
  }
}
