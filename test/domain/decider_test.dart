import 'package:fmodel/src/domain/decider.dart';
import 'package:test/test.dart';
import './examples/numbers/numbers.dart';
import 'support/decider_test_dsl.dart';

sealed class CounterCommand {}

final class AddOne extends CounterCommand {}

final class AddTen extends CounterCommand {}

sealed class CounterEvent {}

final class OneAdded extends CounterEvent {}

final class TenAdded extends CounterEvent {}

void main() {
  group('evenNumberDecider empty and null tests:', () {
    test('shall return 0 as initial state', () {
      expect(
        evenNumberDecider.initialState,
        EvenNumberState(StateDescription('Initial state'), NumberValue(0)),
      );
    });

    test('shall return empty Stream for NullState and NullCommand', () async {
      await expectLater(
        evenNumberDecider.decide(null, evenNumberDecider.initialState),
        emitsDone, // Completes without emitting any event.
      );
    });

    test('shall return current state for null', () {
      expect(
        evenNumberDecider.initialState,
        evenNumberDecider.evolve(evenNumberDecider.initialState, null),
      );
    });
  });

  group('oddNumberDecider empty and null tests:', () {
    test('shall return 0 as initial state', () {
      expect(
        oddNumberDecider.initialState,
        OddNumberState(StateDescription('Initial state'), NumberValue(0)),
      );
    });

    test('shall return empty Stream for NullState and NullCommand', () async {
      await expectLater(
        oddNumberDecider.decide(null, oddNumberDecider.initialState),
        emitsDone, // Completes without emitting any event.
      );
    });

    test('shall return current state for NullEvent', () {
      expect(
        oddNumberDecider.initialState,
        oddNumberDecider.evolve(oddNumberDecider.initialState, null),
      );
    });
  });

  group('Event sourced decider tests:', () {
    test('add even number', () async {
      await evenNumberDecider
          .givenEvents(const Iterable.empty())
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))]);
    });

    test('given previous state, add even number', () async {
      await evenNumberDecider
          .givenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))])
          .whenCommand(AddEvenNumber(StateDescription("4"), NumberValue(4)))
          .thenEvents([EvenNumberAdded(StateDescription("4"), NumberValue(6))]);
    });

    test('given previous state, substract even number', () async {
      await evenNumberDecider
          .givenEvents([EvenNumberAdded(StateDescription("8"), NumberValue(8))])
          .whenCommand(
            SubtractEvenNumber(StateDescription("2"), NumberValue(2)),
          )
          .thenEvents([
            EvenNumberSubtracted(StateDescription("2"), NumberValue(6)),
          ]);
    });

    test('given previous state, add odd number', () async {
      await oddNumberDecider
          .givenEvents([OddNumberAdded(StateDescription("3"), NumberValue(3))])
          .whenCommand(AddOddNumber(StateDescription("1"), NumberValue(1)))
          .thenEvents([OddNumberAdded(StateDescription("1"), NumberValue(4))]);
    });

    test('given previous state, substract odd number', () async {
      await oddNumberDecider
          .givenEvents([OddNumberAdded(StateDescription("3"), NumberValue(3))])
          .whenCommand(SubtractOddNumber(StateDescription("1"), NumberValue(1)))
          .thenEvents([
            OddNumberSubtracted(StateDescription("1"), NumberValue(2)),
          ]);
    });
  });

  group('State-stored Decider tests:', () {
    test('add even number', () async {
      await evenNumberDecider
          .givenState(evenNumberDecider.initialState)
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 2"),
              NumberValue(2),
            ),
          );
    });

    test('given previous state, add even number', () async {
      await evenNumberDecider
          .givenState(EvenNumberState(StateDescription("2"), NumberValue(2)))
          .whenCommand(AddEvenNumber(StateDescription("4"), NumberValue(4)))
          .thenState(
            EvenNumberState(StateDescription("2 + 4"), NumberValue(6)),
          );
    });

    test('given previous state, subtract even number', () async {
      await evenNumberDecider
          .givenState(EvenNumberState(StateDescription("6"), NumberValue(6)))
          .whenCommand(
            SubtractEvenNumber(StateDescription("2"), NumberValue(2)),
          )
          .thenState(
            EvenNumberState(StateDescription("6 - 2"), NumberValue(4)),
          );
    });

    test('add odd number', () async {
      await oddNumberDecider
          .givenState(oddNumberDecider.initialState)
          .whenCommand(AddOddNumber(StateDescription("3"), NumberValue(3)))
          .thenState(
            OddNumberState(
              StateDescription("Initial state + 3"),
              NumberValue(3),
            ),
          );
    });

    test('given previous state, add odd number', () async {
      await oddNumberDecider
          .givenState(OddNumberState(StateDescription("3"), NumberValue(3)))
          .whenCommand(AddOddNumber(StateDescription("1"), NumberValue(1)))
          .thenState(OddNumberState(StateDescription("3 + 1"), NumberValue(4)));
    });

    test('given previous state, subtract odd number', () async {
      await oddNumberDecider
          .givenState(OddNumberState(StateDescription("3"), NumberValue(3)))
          .whenCommand(SubtractOddNumber(StateDescription("1"), NumberValue(1)))
          .thenState(OddNumberState(StateDescription("3 - 1"), NumberValue(2)));
    });
  });

  group('Mapped Decider tests:', () {
    test('Event-sourced Mapped Decider '
        '(left map over Command parameter) - add even number', () async {
      final mappedDecider = evenNumberDecider.mapLeftOnCommand<int>(
        (commandNumber) => AddEvenNumber(
          StateDescription(commandNumber.toString()),
          NumberValue(commandNumber),
        ),
      );

      await mappedDecider
          .givenEvents(const Iterable.empty())
          .whenCommand(2)
          .thenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))]);
    });

    test('State-stored Mapped Decider '
        '(left map over Command parameter) - add even number', () async {
      final mappedDecider = evenNumberDecider.mapLeftOnCommand<int>(
        (commandNumber) => AddEvenNumber(
          StateDescription(commandNumber.toString()),
          NumberValue(commandNumber),
        ),
      );

      await mappedDecider
          .givenState(mappedDecider.initialState)
          .whenCommand(2)
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 2"),
              NumberValue(2),
            ),
          );
    });

    test('Event-sourced Mapped Decider '
        '(dimap over Event parameter) - add even number', () async {
      final mappedDecider = evenNumberDecider.dimapOnEvent<int?>(
        fr: (evenNumberEvent) => evenNumberEvent?.value.value,
        fl: (number) => number == null
            ? null
            : EvenNumberAdded(
                StateDescription(number.toString()),
                NumberValue(number),
              ),
      );

      await mappedDecider
          .givenEvents(const Iterable.empty())
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenEvents([2]);
    });

    test('State-stored Mapped Decider '
        '(dimap over Event parameter) - add even number', () async {
      final mappedDecider = evenNumberDecider.dimapOnEvent<int?>(
        fr: (evenNumberEvent) => evenNumberEvent?.value.value,
        fl: (number) => number == null
            ? null
            : EvenNumberAdded(
                StateDescription(number.toString()),
                NumberValue(number),
              ),
      );

      await mappedDecider
          .givenState(mappedDecider.initialState)
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenState(
            EvenNumberState(
              StateDescription("Initial state + 2"),
              NumberValue(2),
            ),
          );
    });

    test('Event-sourced Mapped Decider '
        '(dimap over State parameter) - add even number', () async {
      final mappedDecider = evenNumberDecider.dimapOnState<int>(
        fr: (evenNumberState) => evenNumberState.value.value,
        fl: (number) => EvenNumberState(
          StateDescription(number.toString()),
          NumberValue(number),
        ),
      );

      await mappedDecider
          .givenEvents(const Iterable.empty())
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenEvents([EvenNumberAdded(StateDescription("2"), NumberValue(2))]);
    });

    test('State-stored Mapped Decider '
        '(dimap over State parameter) - add even number', () async {
      final mappedDecider = evenNumberDecider.dimapOnState<int>(
        fr: (evenNumberState) => evenNumberState.value.value,
        fl: (number) => EvenNumberState(
          StateDescription(number.toString()),
          NumberValue(number),
        ),
      );

      await mappedDecider
          .givenState(mappedDecider.initialState)
          .whenCommand(AddEvenNumber(StateDescription("2"), NumberValue(2)))
          .thenState(2);
    });
  });

  group('Combined Decider tests:', () {
    final combinedDecider =
        DeciderCombineExt<
              EvenNumberCommand?,
              EvenNumberState,
              EvenNumberEvent?,
              NumberCommand?,
              NumberEvent?
            >(evenNumberDecider)
            .combine<OddNumberCommand?, OddNumberState, OddNumberEvent?>(
              oddNumberDecider,
            );

    test('shall combine initial states as a pair', () {
      expect(combinedDecider.initialState, (
        EvenNumberState(StateDescription('Initial state'), NumberValue(0)),
        OddNumberState(StateDescription('Initial state'), NumberValue(0)),
      ));
    });

    test('Event-sourced - shall add even number', () async {
      await combinedDecider
          .givenEvents(const Iterable.empty())
          .whenCommand(AddEvenNumber(StateDescription('2'), NumberValue(2)))
          .thenEvents([EvenNumberAdded(StateDescription('2'), NumberValue(2))]);
    });

    test('Event-sourced - shall add odd number', () async {
      await combinedDecider
          .givenEvents(const Iterable.empty())
          .whenCommand(AddOddNumber(StateDescription('3'), NumberValue(3)))
          .thenEvents([OddNumberAdded(StateDescription('3'), NumberValue(3))]);
    });

    test('Event-sourced - given events shall subtract even number', () async {
      await combinedDecider
          .givenEvents([EvenNumberAdded(StateDescription('6'), NumberValue(6))])
          .whenCommand(
            SubtractEvenNumber(StateDescription('2'), NumberValue(2)),
          )
          .thenEvents([
            EvenNumberSubtracted(StateDescription('2'), NumberValue(4)),
          ]);
    });

    test('Event-sourced - shall subtract odd number', () async {
      await combinedDecider
          .givenEvents([OddNumberAdded(StateDescription('5'), NumberValue(5))])
          .whenCommand(SubtractOddNumber(StateDescription('3'), NumberValue(3)))
          .thenEvents([
            OddNumberSubtracted(StateDescription('3'), NumberValue(2)),
          ]);
    });

    test('State-sourced - shall add even number', () async {
      await combinedDecider
          .givenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ))
          .whenCommand(AddEvenNumber(StateDescription('2'), NumberValue(2)))
          .thenState((
            EvenNumberState(StateDescription('6 + 2'), NumberValue(8)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ));
    });

    test('State-sourced - shall add odd number', () async {
      await combinedDecider
          .givenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ))
          .whenCommand(AddOddNumber(StateDescription('3'), NumberValue(3)))
          .thenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5 + 3'), NumberValue(8)),
          ));
    });

    test('State-sourced - given events shall subtract even number', () async {
      await combinedDecider
          .givenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ))
          .whenCommand(
            SubtractEvenNumber(StateDescription('2'), NumberValue(2)),
          )
          .thenState((
            EvenNumberState(StateDescription('6 - 2'), NumberValue(4)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ));
    });

    test('State-sourced - shall subtract odd number', () async {
      await combinedDecider
          .givenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ))
          .whenCommand(SubtractOddNumber(StateDescription('3'), NumberValue(3)))
          .thenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5 - 3'), NumberValue(2)),
          ));
    });

    test('Event-sourced - unrelated command emits no events', () async {
      await combinedDecider
          .givenEvents([
            EvenNumberAdded(StateDescription('2'), NumberValue(2)),
            OddNumberAdded(StateDescription('3'), NumberValue(3)),
          ])
          .whenCommand(null)
          .thenEvents(const []);
    });
  });

  group('Decider API parity tests', () {
    test('Decider implements Decider contract', () {
      final Decider<EvenNumberCommand?, EvenNumberState, EvenNumberEvent?>
      contract = evenNumberDecider;
      expect(
        contract.initialState,
        EvenNumberState(StateDescription('Initial state'), NumberValue(0)),
      );
    });

    test('combineViaTuples combines odd/even deciders', () async {
      final combinedDecider =
          DeciderCombineExt<
                EvenNumberCommand?,
                EvenNumberState,
                EvenNumberEvent?,
                NumberCommand?,
                NumberEvent?
              >(evenNumberDecider)
              .combineViaTuples<
                OddNumberCommand?,
                OddNumberState,
                OddNumberEvent?
              >(oddNumberDecider);

      await combinedDecider
          .givenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5'), NumberValue(5)),
          ))
          .whenCommand(AddOddNumber(StateDescription('3'), NumberValue(3)))
          .thenState((
            EvenNumberState(StateDescription('6'), NumberValue(6)),
            OddNumberState(StateDescription('5 + 3'), NumberValue(8)),
          ));
    });

    test('combineViaTuples supports non-null command/event types', () async {
      final leftDecider = Decider<AddOne, int, OneAdded>(
        initialState: 0,
        decide: (command, state) async* {
          yield OneAdded();
        },
        evolve: (state, event) => state + 1,
      );
      final rightDecider = Decider<AddTen, int, TenAdded>(
        initialState: 0,
        decide: (command, state) async* {
          yield TenAdded();
        },
        evolve: (state, event) => state + 10,
      );

      final combinedDecider =
          DeciderCombineExt<
                AddOne,
                int,
                OneAdded,
                CounterCommand,
                CounterEvent
              >(leftDecider)
              .combineViaTuples<AddTen, int, TenAdded>(rightDecider);

      await combinedDecider.givenState((0, 0)).whenCommand(AddTen()).thenState((
        0,
        10,
      ));
    });

    test('combine merges map-like state', () async {
      final evenStateDecider =
          Decider<AddEvenNumber, Map<String, int>, EvenNumberAdded>(
            initialState: {'even': 0},
            decide: (command, state) async* {
              yield EvenNumberAdded(
                command.description,
                NumberValue(state['even']! + command.value.value),
              );
            },
            evolve: (state, event) => {'even': event.value.value},
          );
      final oddStateDecider =
          Decider<AddOddNumber, Map<String, int>, OddNumberAdded>(
            initialState: {'odd': 0},
            decide: (command, state) async* {
              yield OddNumberAdded(
                command.description,
                NumberValue(state['odd']! + command.value.value),
              );
            },
            evolve: (state, event) => {'odd': event.value.value},
          );

      final combinedDecider =
          DeciderCombineExt<
                AddEvenNumber,
                Map<String, int>,
                EvenNumberAdded,
                NumberCommand,
                NumberEvent
              >(evenStateDecider)
              .combineViaMerge<
                AddOddNumber,
                Map<String, int>,
                OddNumberAdded,
                Map<String, int>
              >(
                oddStateDecider,
                leftState: (state) => {'even': state['even']!},
                rightState: (state) => {'odd': state['odd']!},
                mergeState: (left, right) => {...right, ...left},
              );

      await combinedDecider
          .givenState({'even': 0, 'odd': 1})
          .whenCommand(AddEvenNumber(StateDescription('2'), NumberValue(2)))
          .thenState({'even': 2, 'odd': 1});
    });

    test(
      'combineViaMerge updates right state when right command is handled',
      () async {
        final evenStateDecider =
            Decider<AddEvenNumber, Map<String, int>, EvenNumberAdded>(
              initialState: {'even': 0},
              decide: (command, state) async* {
                yield EvenNumberAdded(
                  command.description,
                  NumberValue(state['even']! + command.value.value),
                );
              },
              evolve: (state, event) => {'even': event.value.value},
            );
        final oddStateDecider =
            Decider<AddOddNumber, Map<String, int>, OddNumberAdded>(
              initialState: {'odd': 0},
              decide: (command, state) async* {
                yield OddNumberAdded(
                  command.description,
                  NumberValue(state['odd']! + command.value.value),
                );
              },
              evolve: (state, event) => {'odd': event.value.value},
            );

        final combinedDecider =
            DeciderCombineExt<
                  AddEvenNumber,
                  Map<String, int>,
                  EvenNumberAdded,
                  NumberCommand,
                  NumberEvent
                >(evenStateDecider)
                .combineViaMerge<
                  AddOddNumber,
                  Map<String, int>,
                  OddNumberAdded,
                  Map<String, int>
                >(
                  oddStateDecider,
                  leftState: (state) => {'even': state['even']!},
                  rightState: (state) => {'odd': state['odd']!},
                  mergeState: (left, right) => {...right, ...left},
                );

        await combinedDecider
            .givenState({'even': 2, 'odd': 1})
            .whenCommand(AddOddNumber(StateDescription('4'), NumberValue(4)))
            .thenState({'even': 2, 'odd': 5});
      },
    );

    test('combineViaMerge ignores unrelated events while evolving', () {
      final evenStateDecider =
          Decider<AddEvenNumber, Map<String, int>, EvenNumberAdded>(
            initialState: {'even': 0},
            decide: (command, state) async* {
              yield EvenNumberAdded(
                command.description,
                NumberValue(state['even']! + command.value.value),
              );
            },
            evolve: (state, event) => {'even': event.value.value},
          );
      final oddStateDecider =
          Decider<AddOddNumber, Map<String, int>, OddNumberAdded>(
            initialState: {'odd': 0},
            decide: (command, state) async* {
              yield OddNumberAdded(
                command.description,
                NumberValue(state['odd']! + command.value.value),
              );
            },
            evolve: (state, event) => {'odd': event.value.value},
          );

      final combinedDecider =
          DeciderCombineExt<
                AddEvenNumber,
                Map<String, int>,
                EvenNumberAdded,
                NumberCommand,
                NumberEvent
              >(evenStateDecider)
              .combineViaMerge<
                AddOddNumber,
                Map<String, int>,
                OddNumberAdded,
                Map<String, int>
              >(
                oddStateDecider,
                leftState: (state) => {'even': state['even']!},
                rightState: (state) => {'odd': state['odd']!},
                mergeState: (left, right) => {...right, ...left},
              );

      expect(
        combinedDecider.evolve({
          'even': 2,
          'odd': 5,
        }, OddNumberSubtracted(StateDescription('3'), NumberValue(2))),
        {'even': 2, 'odd': 5},
      );
    });
  });
}
