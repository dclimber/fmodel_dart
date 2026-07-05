import 'package:fmodel/fmodel.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A simple state store that is initially empty.
EvenNumberState _evenNumberStateStorage = EvenNumberState(
  StateDescription("0"),
  NumberValue(0),
);

/// Even number repository implementation.
class EvenNumberStateRepository
    with StateRepositoryDefaults<EvenNumberCommand?, EvenNumberState>
    implements
        StateRepository<
          EvenNumberCommand?,
          EvenNumberState,
          NoMetadata,
          NoMetadata
        > {
  @override
  Future<EvenNumberState> fetchState(EvenNumberCommand? command) async {
    return _evenNumberStateStorage;
  }

  @override
  Future<EvenNumberState> save(EvenNumberState state) async {
    _evenNumberStateStorage = state;
    return _evenNumberStateStorage;
  }

  void deleteAll() {
    _evenNumberStateStorage = EvenNumberState(
      StateDescription("0"),
      NumberValue(0),
    );
  }
}
