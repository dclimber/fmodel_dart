import '../domain/view.dart';

/// Mixin that formalizes the `View State Computation` algorithm for [View].
mixin ViewStateComputation<S, E> implements ViewContract<S, E> {
  /// Computes new state based on the event.
  ///
  /// - `state`: current state of type `S`, or `null` to use [initialState]
  /// - `event`: event of type `E`
  ///
  /// Returns the newly computed state of type `S`.
  S computeNewState(S? state, E event) => evolve(state ?? initialState, event);
}
