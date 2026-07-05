/// A decision function from a command and current state to emitted events.
typedef Decide<C, S, E> = Stream<E> Function(C command, S state);

/// A state transition function from a current state and event to a new state.
typedef Evolve<S, E> = S Function(S state, E event);

/// A reaction function from an action result to emitted follow-up actions.
typedef React<AR, A> = Stream<A> Function(AR actionResult);
