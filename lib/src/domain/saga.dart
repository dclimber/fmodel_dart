import './function_types.dart';

/// An interface of the [Saga].
///
/// - `AR`: Action Result type
/// - `A`: Action type
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Ivan Dugalic (`@idugalic`).
abstract interface class SagaContract<AR, A> {
  React<AR, A> get react;
}

/// Saga DSL - a convenient builder-style constructor for [Saga].
///
/// - `AR`: action result type
/// - `A`: action type
///
/// Kotlin parity note:
/// Kotlin models this as `ISaga<in AR, out A>`. Dart generic parameters are
/// invariant, so variance is represented by usage patterns instead.
///
/// Example:
/// ```dart
/// final mySaga = saga<NumberEvent, NumberCommand>((numberEvent) async* {
///   // emit commands/actions based on event/action-result
/// });
/// ```
Saga<AR, A> saga<AR, A>(React<AR, A> react) => Saga(react: react);

/// [Saga] is a datatype that represents a central point of control deciding
/// what to execute next (`A`).
///
/// It maps action results (`AR`, usually events) into next actions (`A`,
/// usually commands).
///
/// Saga does not maintain state.
///
/// Ported to Dart by GitHub user `@dclimber`, based on the original Kotlin
/// design by Ivan Dugalic (`@idugalic`).
final class Saga<AR, A> implements SagaContract<AR, A> {
  const Saga({required this.react});

  /// A function that reacts to an action result and emits follow-up actions.
  @override
  final React<AR, A> react;
}

/// Mapping operations for [Saga].
extension SagaMapExt<AR, A> on Saga<AR, A> {
  /// Left-map on AR/ActionResult parameter (contravariant).
  Saga<ARn, A> mapLeftOnActionResult<ARn>(AR Function(ARn) f) {
    return Saga<ARn, A>(react: (actionResult) => react(f(actionResult)));
  }

  /// Right-map on A/Action parameter (covariant).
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
