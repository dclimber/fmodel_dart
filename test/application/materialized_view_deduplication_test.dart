import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

import '../domain/examples/numbers/api/api.dart';
import '../domain/examples/numbers/even/query/even_number_view.dart';
import 'examples/numbers/even/query/even_number_locking_deduplication_view_repository.dart';

void main() {
  test(
    'locking deduplication materialized view rejects duplicate event version',
    () async {
      final repository = EvenNumberLockingDeduplicationViewRepository();
      repository.deleteAll();

      final materializedView = createMaterializedLockingDeduplicationView(
        view: evenNumberView,
        viewStateLockingDeduplicationRepository: repository,
      );

      await materializedView.handleOptimisticallyWithDeduplication((
        EvenNumberAdded(StateDescription('2'), NumberValue(2)),
        1,
      ));

      await expectLater(
        () => materializedView.handleOptimisticallyWithDeduplication((
          EvenNumberAdded(StateDescription('2'), NumberValue(2)),
          1,
        )),
        throwsA(isA<Exception>()),
      );
    },
  );
}
