import 'package:fmodel/src/application/view_state_repository.dart';
import 'package:fmodel/fmodel.dart';
import '../../../../../domain/examples/numbers/api/api.dart';

/// A very simple state store ;)  It is initially empty.
EvenNumberState? _evenNumberStateStorage;

/// Even number repository implementation
final class EvenNumberViewRepository
    with ViewStateRepositoryDefaults<EvenNumberEvent?, EvenNumberState>
    implements
        ViewStateRepository<EvenNumberEvent?, EvenNumberState, NoMetaData> {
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
