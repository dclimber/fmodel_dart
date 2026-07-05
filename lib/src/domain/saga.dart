import './function_types.dart';

/// Contract for reacting to action results with follow-up actions.
abstract interface class SagaContract<AR, A> {
  /// Emits follow-up actions for an action result.
  React<AR, A> get react;
}

/// Creates a [Saga] from a reaction function.
///
/// This helper keeps call sites concise when a named [Saga] constructor would
/// add noise.
///
/// ```dart
/// final mySaga = saga<NumberEvent, NumberCommand>((numberEvent) async* {
///   // Emit commands based on an event.
/// });
/// ```
Saga<AR, A> saga<AR, A>(React<AR, A> react) => Saga(react: react);

/// Reacts to action results by emitting follow-up actions.
///
/// A saga is stateless. It maps action results, often events, into next
/// actions, often commands.
final class Saga<AR, A> implements SagaContract<AR, A> {
  /// Creates a [Saga].
  const Saga({required this.react});

  /// Function that emits follow-up actions for an action result.
  @override
  final React<AR, A> react;
}

/// Mapping operations for [Saga].
extension SagaMapExt<AR, A> on Saga<AR, A> {
  /// Adapts this saga to accept another action-result type.
  Saga<ARn, A> mapLeftOnActionResult<ARn>(AR Function(ARn) f) {
    return Saga<ARn, A>(react: (actionResult) => react(f(actionResult)));
  }

  /// Adapts this saga to emit another action type.
  Saga<AR, An> mapOnAction<An>(An Function(A) f) {
    return Saga<AR, An>(
      react: (actionResult) async* {
        await for (final action in react(actionResult)) {
          yield f(action);
        }
      },
    );
  }
}

/// Combination operations for [Saga].
extension SagaCombineExt<AR, A> on Saga<AR?, A> {
  /// Combines two sagas into one saga.
  ///
  /// Especially convenient when:
  /// - `AR` and `AR2` have common supertype `ARSuper`, or
  /// - `A` and `A2` have common supertype `ASuper`.
  Saga<ARSuper, ASuper> combine<AR2, A2, ARSuper, ASuper>(
    Saga<AR2?, A2> other,
  ) {
    final sagaX = mapLeftOnActionResult<ARSuper>(
      (value) => value is AR ? value : null,
    ).mapOnAction<ASuper>((action) => action as ASuper);
    final sagaY = other
        .mapLeftOnActionResult<ARSuper>((value) => value is AR2 ? value : null)
        .mapOnAction<ASuper>((action) => action as ASuper);

    return Saga<ARSuper, ASuper>(
      react: (actionResult) async* {
        yield* sagaX.react(actionResult);
        yield* sagaY.react(actionResult);
      },
    );
  }
}
