import 'package:fmodel/src/application/view_state_repository.dart';
import 'package:fmodel/src/application/metadata.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;)  It is initially empty.
(EvenNumberState, int) _evenNumberStateStorage = (
  EvenNumberState(StateDescription("0"), NumberValue(0)),
  0,
);

/// Even number repository implementation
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
          NoMetaData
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
    EvenNumberState newState;
    var version = 0;
    if (state != null) {
      newState = state;
    } else {
      newState = EvenNumberState(StateDescription("0"), NumberValue(0));
    }
    if (currentStateVersion != null) {
      version = currentStateVersion;
    }
    if (eventVersion != (version + 1)) {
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
