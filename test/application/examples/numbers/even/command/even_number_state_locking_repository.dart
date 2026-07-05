import 'package:fmodel/fmodel.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;) It is initially empty.
(EvenNumberState, int) _evenNumberStateStorage = (
  EvenNumberState(StateDescription("0"), NumberValue(0)),
  0,
);

/// Even number locking repository implementation.
final class EvenNumberLockingStateRepository
    with
        StateLockingRepositoryDefaults<EvenNumberCommand?, EvenNumberState, int>
    implements
        StateLockingRepository<
          EvenNumberCommand?,
          EvenNumberState,
          int,
          NoMetaData,
          NoMetaData
        > {
  @override
  Future<(EvenNumberState?, int?)> fetchState(
    EvenNumberCommand? command,
  ) async {
    return _evenNumberStateStorage;
  }

  @override
  Future<(EvenNumberState, int)> save(
    EvenNumberState state,
    int? currentStateVersion,
  ) async {
    // TODO: compare the versions and throw an exception if they don't match.
    if (currentStateVersion != null) {
      _evenNumberStateStorage = (state, currentStateVersion + 1);
    } else {
      _evenNumberStateStorage = (state, 0);
    }

    return _evenNumberStateStorage;
  }

  void deleteAll() {
    _evenNumberStateStorage = (
      EvenNumberState(StateDescription("0"), NumberValue(0)),
      0,
    );
  }
}
