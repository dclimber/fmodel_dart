import 'package:fmodel/src/application/view_state_repository.dart';
import 'package:fmodel/src/application/metadata.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;)  It is initially empty.
(EvenNumberState, int) _evenNumberStateStorage = (
  EvenNumberState(StateDescription("0"), NumberValue(0)),
  0,
);

/// Even number repository implementation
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
          NoMetaData
        > {
  @override
  Future<(EvenNumberState?, int?)> fetchState(EvenNumberEvent? event) async =>
      _evenNumberStateStorage;

  @override
  Future<(EvenNumberState, int)> save(
    EvenNumberState? state,
    int? currentStateVersion,
  ) async {
    // TODO: compare the versions and throw an exception if they dont match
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
