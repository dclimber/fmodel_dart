import 'package:fmodel/application.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A simple state store that is initially empty.
(EvenNumberState, int) _evenNumberStateStorage = (
  EvenNumberState(StateDescription("0"), NumberValue(0)),
  0,
);

/// Even number repository implementation.
final class EvenNumberLockingDeduplicationViewRepository
    with
        ViewStateLockingDeduplicationRepositoryDefaults<
          EvenNumberEvent?,
          EvenNumberState,
          int,
          int
        >
    implements
        ViewStateLockingDeduplicationRepository<
          EvenNumberEvent?,
          EvenNumberState,
          int,
          int,
          NoMetadata
        > {
  @override
  Future<(EvenNumberState?, int?)> fetchState(EvenNumberEvent? event) async =>
      _evenNumberStateStorage;

  @override
  Future<(EvenNumberState, int)> save(
    EvenNumberState? state,
    int eventVersion,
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
    if (eventVersion != (storedStateVersion + 1)) {
      throw Exception("Duplicate event!");
    }
    if (currentStateVersion != null) {
      _evenNumberStateStorage = (newState, eventVersion);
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
