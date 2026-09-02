import 'package:test/test.dart';

import '../domain/examples/numbers/api/api.dart';
import 'examples/numbers/even/command/even_number_locking_repository.dart';
import 'examples/numbers/even/command/even_number_state_locking_repository.dart';
import 'examples/numbers/even/query/even_number_locking_view_repository.dart';
import 'examples/numbers/even/query/even_number_locking_deduplication_view_repository.dart';
import 'examples/numbers/number_locking_repository.dart';

void main() {
  test('event locking repository rejects a stale version', () async {
    final repository = EvenNumberLockingRepository();
    repository.deleteAll();

    await repository
        .saveAtVersion(
          Stream.value(EvenNumberAdded(StateDescription('2'), NumberValue(2))),
          null,
        )
        .drain<void>();

    await expectLater(
      repository
          .saveAtVersion(
            Stream.value(
              EvenNumberAdded(StateDescription('4'), NumberValue(4)),
            ),
            null,
          )
          .drain<void>(),
      throwsA(isA<StateError>()),
    );
  });

  test('combined event locking repository rejects a stale version', () async {
    final repository = NumberLockingEventRepository();
    repository.deleteAll();

    await repository
        .saveAtVersion(
          Stream.value(EvenNumberAdded(StateDescription('2'), NumberValue(2))),
          null,
        )
        .drain<void>();

    await expectLater(
      repository
          .saveAtVersion(
            Stream.value(OddNumberAdded(StateDescription('3'), NumberValue(3))),
            null,
          )
          .drain<void>(),
      throwsA(isA<StateError>()),
    );
  });

  test('state locking repository rejects a stale version', () async {
    final repository = EvenNumberLockingStateRepository();
    repository.deleteAll();

    await repository.save(
      EvenNumberState(StateDescription('2'), NumberValue(2)),
      0,
    );

    await expectLater(
      repository.save(
        EvenNumberState(StateDescription('4'), NumberValue(4)),
        0,
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('view locking repository rejects a stale version', () async {
    final repository = EvenNumberLockingViewRepository();
    repository.deleteAll();

    await repository.save(
      EvenNumberState(StateDescription('2'), NumberValue(2)),
      0,
    );

    await expectLater(
      repository.save(
        EvenNumberState(StateDescription('4'), NumberValue(4)),
        0,
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('deduplicating view repository rejects a stale state version', () async {
    final repository = EvenNumberLockingDeduplicationViewRepository();
    repository.deleteAll();

    await repository.save(
      EvenNumberState(StateDescription('2'), NumberValue(2)),
      1,
      0,
    );
    await repository.save(
      EvenNumberState(StateDescription('4'), NumberValue(4)),
      2,
      1,
    );

    await expectLater(
      repository.save(
        EvenNumberState(StateDescription('6'), NumberValue(6)),
        2,
        1,
      ),
      throwsA(isA<StateError>()),
    );
  });
}
