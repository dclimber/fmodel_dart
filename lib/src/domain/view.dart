import './function_types.dart';

/// View interface
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Ivan Dugalic (`@idugalic`).
abstract interface class ViewContract<S, E> {
  S get initialState;
  Evolve<S, E> get evolve;
}

/// [View] represents an event-handling algorithm that translates events into
/// denormalized/query-ready state.
///
/// It is parameterized by:
/// - `S`: state type
/// - `E`: event type
///
/// The behavior is generic across these types.
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Ivan Dugalic (`@idugalic`).
final class View<S, E> implements ViewContract<S, E> {
  /// Creates a [View].
  const View({required this.initialState, required this.evolve});

  /// A pure function that applies an event to state.
  @override
  final Evolve<S, E> evolve;

  /// Initial state.
  @override
  final S initialState;
}

/// Mapping operations for [View].
extension ViewMapLeftOnEventExt<S, E> on View<S, E> {
  /// Left-map over event (`E`).
  ///
  /// Transforms a new event type `En` into this view's event type `E`.
  View<S, En> mapLeftOnEvent<En>(E Function(En event) funcL) {
    return View<S, En>(
      evolve: (state, event) => evolve(state, funcL(event)),
      initialState: initialState,
    );
  }
}

/// Di-map over state for [View].
extension ViewDimapOnStateExt<S, E> on View<S, E> {
  /// Transforms the input/output state type.
  ///
  /// - `fr`: transforms incoming state `Sn` to `S`
  /// - `fl`: transforms resulting state `S` to `Sn`
  View<Sn, E> dimapOnState<Sn>({
    required S Function(Sn state) fr,
    required Sn Function(S state) fl,
  }) {
    return View<Sn, E>(
      evolve: (state, event) => fl(evolve(fr(state), event)),
      initialState: fl(initialState),
    );
  }
}

/// Combines two [View]s into one tuple-state [View].
///
/// Works when both event types can be upcast to shared supertype [ESuper].
final class ViewCombineExt<S, E, SSuper, ESuper> {
  const ViewCombineExt(this._left);

  final View<S, E> _left;

  /// Combines this view with [right], producing state `(S, S2)`.
  View<(S, S2), ESuper> combine<S2, E2 extends ESuper>(View<S2, E2> right) {
    return View<(S, S2), ESuper>(
      evolve: (state, event) {
        final leftState = event is E ? _left.evolve(state.$1, event) : state.$1;
        final rightState = event is E2
            ? right.evolve(state.$2, event)
            : state.$2;
        return (leftState, rightState);
      },
      initialState: (_left.initialState, right.initialState),
    );
  }
}
