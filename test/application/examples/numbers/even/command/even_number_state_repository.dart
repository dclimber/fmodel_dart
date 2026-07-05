import 'package:fmodel/fmodel.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;)  It is initially empty.
EvenNumberState _evenNumberStateStorage = EvenNumberState(
  StateDescription("0"),
  NumberValue(0),
);

/// Even number repository implementation
class EvenNumberStateRepository
    with StateRepositoryDefaults<EvenNumberCommand?, EvenNumberState>
    implements
        StateRepository<
          EvenNumberCommand?,
          EvenNumberState,
          NoMetaData,
          NoMetaData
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
