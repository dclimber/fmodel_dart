import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

void main() {
  group('SagaManager', () {
    test('handle publishes actions produced by saga', () async {
      final sagaManager = createSagaManager(
        saga: Saga<OddNumberEvent, EvenNumberCommand>(
          react: (event) async* {
            yield MultiplyEvenNumber(event.value + 1);
          },
        ),
        actionPublisher: createActionPublisher(
          publish: (actions) => actions,
          publishWithMetaData: (actions) => actions.map(
            (actionAndMetaData) => (actionAndMetaData.$1, actionAndMetaData.$2),
          ),
        ),
      );

      final publishedActions = await sagaManager
          .handle(OddNumberEvent(1))
          .toList();

      expect(publishedActions, [MultiplyEvenNumber(2)]);
    });

    test(
      'handleWithMetaData carries action-result metadata into publishing',
      () async {
        final sagaManager = createSagaManager(
          saga: Saga<OddNumberEvent, EvenNumberCommand>(
            react: (event) async* {
              yield AddEvenNumber(event.value + 1);
            },
          ),
          actionPublisher:
              createActionPublisher<
                EvenNumberCommand,
                ActionResultMetaData,
                ActionMetaData
              >(
                publish: (actions) => actions,
                publishWithMetaData: (actions) => actions.map(
                  (actionAndMetaData) => (
                    actionAndMetaData.$1,
                    ActionMetaData(actionAndMetaData.$2.correlationId),
                  ),
                ),
              ),
        );

        final publishedActions = await sagaManager
            .handleWithMetaData(
              OddNumberEvent(1),
              const ActionResultMetaData('corr-1'),
            )
            .toList();

        expect(publishedActions, [
          (AddEvenNumber(2), const ActionMetaData('corr-1')),
        ]);
      },
    );
  });
}

final class OddNumberEvent {
  const OddNumberEvent(this.value);

  final int value;

  @override
  bool operator ==(Object other) =>
      other is OddNumberEvent && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

sealed class EvenNumberCommand {
  const EvenNumberCommand(this.value);

  final int value;

  @override
  bool operator ==(Object other) =>
      other is EvenNumberCommand &&
      other.runtimeType == runtimeType &&
      other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);
}

final class AddEvenNumber extends EvenNumberCommand {
  const AddEvenNumber(super.value);
}

final class MultiplyEvenNumber extends EvenNumberCommand {
  const MultiplyEvenNumber(super.value);
}

final class ActionResultMetaData {
  const ActionResultMetaData(this.correlationId);

  final String correlationId;

  @override
  bool operator ==(Object other) =>
      other is ActionResultMetaData && other.correlationId == correlationId;

  @override
  int get hashCode => correlationId.hashCode;
}

final class ActionMetaData {
  const ActionMetaData(this.correlationId);

  final String correlationId;

  @override
  bool operator ==(Object other) =>
      other is ActionMetaData && other.correlationId == correlationId;

  @override
  int get hashCode => correlationId.hashCode;
}
