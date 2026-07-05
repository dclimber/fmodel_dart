import 'package:test/test.dart';
import 'examples/numbers/even/query/even_number_ephemeral_view_repository.dart';
import 'support/view_test_dsl.dart';
import '../domain/examples/numbers/even/query/even_number_view.dart';
import '../domain/examples/numbers/api/api.dart';

void main() {
  final ephemeralViewRepository = evenNumberEphemeralViewRepository();

  group("Ephemeral View tests:", () {
    test("load number flow 1", () async {
      await evenNumberView
          .givenEphemeralRepository(ephemeralViewRepository)
          .whenQuery(1)
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + Number 2 + Number 4"),
              NumberValue(6),
            ),
          );
    });

    test("load number flow 2", () async {
      await evenNumberView
          .givenEphemeralRepository(ephemeralViewRepository)
          .whenQuery(2)
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + Number 4 - Number 2"),
              NumberValue(2),
            ),
          );
    });

    test("load non-existing number flow", () async {
      await evenNumberView
          .givenEphemeralRepository(ephemeralViewRepository)
          .whenQuery(3)
          .thenState(
            EvenNumberState(StateDescription("Initial state"), NumberValue(0)),
          );
    });
  });
}
