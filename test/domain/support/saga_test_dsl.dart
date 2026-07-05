import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

extension SagaTestDsl<AR, A> on Saga<AR, A> {
  Stream<A> whenActionResult(AR actionResults) => react(actionResults);
}

extension SagaActionsExpectDsl<A> on Stream<A> {
  Future<void> expectActions(Iterable<A> expected) {
    return expectLater(this, emitsInOrder([...expected, emitsDone]));
  }
}
