import './function_types.dart';

/// Contract for folding events into query-side state.
abstract interface class ViewContract<S, E> {
  /// State used before any events have been applied.
  S get initialState;

  /// Applies an event to a state and returns the next state.
  Evolve<S, E> get evolve;
}

/// Projects events into denormalized or query-ready state.
///
/// A view is the query-side counterpart to a decider: it has no command
/// handling behavior and only evolves state from events.
final class View<S, E> implements ViewContract<S, E> {
  /// Creates a [View].
  const View({required this.initialState, required this.evolve});

  /// Pure function that applies an event to a state.
  @override
  final Evolve<S, E> evolve;

  /// State used before any events have been applied.
  @override
  final S initialState;
}

/// Mapping operations for [View].
extension ViewMapLeftOnEventExt<S, E> on View<S, E> {
  /// Adapts this view to accept another event type.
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
  /// Creates combination operations for [View] instances.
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
