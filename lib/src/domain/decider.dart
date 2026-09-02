import './function_types.dart';

/// Contract for computing events from commands and evolving state from events.
abstract interface class DeciderContract<C, S, E> {
  /// State used when no prior state exists.
  S get initialState;

  /// Computes new events for a command in the current state.
  Decide<C, S, E> get decide;

  /// Applies an event to a state and returns the next state.
  Evolve<S, E> get evolve;
}

/// Decides which events should happen for a command and state.
///
/// A decider is the core domain model for command handling: [decide] emits
/// events and [evolve] folds those events back into state.
final class Decider<C, S, E> implements DeciderContract<C, S, E> {
  /// Creates a [Decider].
  const Decider({
    required this.decide,
    required this.evolve,
    required this.initialState,
  });

  /// Function that emits events for a command and current state.
  @override
  final Decide<C, S, E> decide;

  /// Pure function that applies an event to a state.
  @override
  final Evolve<S, E> evolve;

  /// State used before any events have been applied.
  @override
  final S initialState;
}

/// Mapping operations for [Decider].
extension DeciderMapExt<C, S, E> on Decider<C, S, E> {
  /// Adapts this decider to accept another command type.
  ///
  /// Transforms a new command type `Cn` into this decider's command type `C`.
  Decider<Cn, S, E> mapLeftOnCommand<Cn>(C Function(Cn) f) {
    return Decider<Cn, S, E>(
      decide: (command, state) => decide(f(command), state),
      evolve: evolve,
      initialState: initialState,
    );
  }

  /// Adapts this decider's event type in both directions.
  ///
  /// - `fl`: transforms incoming event `En` to `E` for [evolve]
  /// - `fr`: transforms emitted event `E` to `En` for [decide]
  Decider<C, S, En> dimapOnEvent<En>({
    required E Function(En) fl,
    required En Function(E) fr,
  }) {
    return Decider<C, S, En>(
      decide: (command, state) async* {
        await for (final event in decide(command, state)) {
          yield fr(event);
        }
      },
      evolve: (state, event) => evolve(state, fl(event)),
      initialState: initialState,
    );
  }

  /// Adapts this decider's state type in both directions.
  ///
  /// - `fl`: transforms incoming state `Sn` to `S`
  /// - `fr`: transforms resulting state `S` to `Sn`
  Decider<C, Sn, E> dimapOnState<Sn>({
    required S Function(Sn) fl,
    required Sn Function(S) fr,
  }) {
    return Decider<C, Sn, E>(
      decide: (command, state) => decide(command, fl(state)),
      evolve: (state, event) => fr(evolve(fl(state), event)),
      initialState: fr(initialState),
    );
  }
}

/// Combine operations for [Decider].
///
/// Works when command/event types can be upcast to shared supertypes.
extension DeciderCombineExt<
  C extends CSuper,
  S,
  E extends ESuper,
  CSuper,
  ESuper
>
    on Decider<C, S, E> {
  /// Combines two deciders into one tuple-state decider.
  Decider<CSuper, (S, S2), ESuper> combine<
    C2 extends CSuper,
    S2,
    E2 extends ESuper
  >(Decider<C2, S2, E2> other) => combineViaTuples(other);

  /// Combines two deciders and keeps their states as a tuple `(S, S2)`.
  Decider<CSuper, (S, S2), ESuper> combineViaTuples<
    C2 extends CSuper,
    S2,
    E2 extends ESuper
  >(Decider<C2, S2, E2> other) {
    return Decider<CSuper, (S, S2), ESuper>(
      decide: (command, state) async* {
        // Keep the order aligned with Kotlin's internal combine.
        // Emit the other decider first, then this one.
        if (command is C2) {
          yield* other.decide(command, state.$2);
        }
        if (command is C) {
          yield* decide(command, state.$1);
        }
      },
      evolve: (state, event) {
        final leftState = event is E ? evolve(state.$1, event) : state.$1;
        final rightState = event is E2
            ? other.evolve(state.$2, event)
            : state.$2;

        return (leftState, rightState);
      },
      initialState: (initialState, other.initialState),
    );
  }

  /// Combines two deciders and merges their states into [SMerged].
  Decider<CSuper, SMerged, ESuper>
  combineViaMerge<C2 extends CSuper, S2, E2 extends ESuper, SMerged>(
    Decider<C2, S2, E2> other, {
    required S Function(SMerged state) leftState,
    required S2 Function(SMerged state) rightState,
    required SMerged Function(S left, S2 right) mergeState,
  }) {
    return Decider<CSuper, SMerged, ESuper>(
      decide: (command, state) async* {
        if (command is C2) {
          yield* other.decide(command, rightState(state));
        }
        if (command is C) {
          yield* decide(command, leftState(state));
        }
      },
      evolve: (state, event) {
        var nextLeft = leftState(state);
        var nextRight = rightState(state);

        if (event is E) {
          nextLeft = evolve(nextLeft, event);
        }
        if (event is E2) {
          nextRight = other.evolve(nextRight, event);
        }

        return mergeState(nextLeft, nextRight);
      },
      initialState: mergeState(initialState, other.initialState),
    );
  }
}
