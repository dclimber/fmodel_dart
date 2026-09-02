import 'package:fmodel/application.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A simple state store that is initially empty.
(EvenNumberState, int) _evenNumberStateStorage = (
  EvenNumberState(StateDescription("0"), NumberValue(0)),
  0,
);

/// Even number repository implementation.
final class EvenNumberLockingViewRepository
    with
        ViewStateLockingRepositoryDefaults<
          EvenNumberEvent?,
          EvenNumberState,
          int
        >
    implements
        ViewStateLockingRepository<
          EvenNumberEvent?,
          EvenNumberState,
          int,
          NoMetadata
        > {
  @override
  Future<(EvenNumberState?, int?)> fetchState(EvenNumberEvent? event) async =>
      _evenNumberStateStorage;

  @override
  Future<(EvenNumberState, int)> save(
    EvenNumberState? state,
    int? currentStateVersion,
  ) async {
    final storedStateVersion = _evenNumberStateStorage.$2;
    if (currentStateVersion != storedStateVersion) {
      final message =
          'Expected state version $currentStateVersion, but found '
          '$storedStateVersion.';
      throw StateError(message);
    }

    EvenNumberState newState;
    if (state != null) {
      newState = state;
    } else {
      newState = EvenNumberState(StateDescription("0"), NumberValue(0));
    }
    if (currentStateVersion != null) {
      _evenNumberStateStorage = (newState, currentStateVersion + 1);
    } else {
      _evenNumberStateStorage = (newState, 0);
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
