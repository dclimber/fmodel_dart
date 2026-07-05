import 'package:fmodel/application.dart';

import '../../../../../domain/examples/numbers/api/api.dart';

/// A simple state store that is initially empty.
EvenNumberState? _evenNumberStateStorage;

/// Even number repository implementation.
final class EvenNumberViewRepository
    with ViewStateRepositoryDefaults<EvenNumberEvent?, EvenNumberState>
    implements
        ViewStateRepository<EvenNumberEvent?, EvenNumberState, NoMetadata> {
  @override
  Future<EvenNumberState?> fetchState(EvenNumberEvent? event) async =>
      _evenNumberStateStorage;

  @override
  Future<EvenNumberState> save(EvenNumberState state) async {
    _evenNumberStateStorage = state;
    return state;
  }

  void deleteAll() {
    _evenNumberStateStorage = null;
  }
}
