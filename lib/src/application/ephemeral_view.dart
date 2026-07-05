import 'ephemeral_view_repository.dart';
import '../domain/function_types.dart';
import '../domain/view.dart';
import 'function_types.dart';

/// [EphemeralView] uses or delegates to a view, via
/// [ViewStateComputation]`<S, E>`, to handle events of type `E` without
/// maintaining a state of projection(s).
///
/// [EphemeralView] extends [ViewStateComputation] and
/// [EphemeralViewRepository], clearly communicating that it is composed of
/// these two behaviors.
///
/// - `S`: Ephemeral View state of type `S`
/// - `E`: Events of type `E` that are handled by the Ephemeral View
/// - `Q`: Query of type `Q`
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Domenic Cassisi.
abstract interface class EphemeralView<S, E, Q>
    implements ViewStateComputation<S, E>, EphemeralViewRepository<E, Q> {
  /// Handles [query] by fetching events and folding them into current state.
  Future<S> handle(Q query);
}

final class _EphemeralView<S, E, Q>
    with ViewStateComputation<S, E>
    implements EphemeralView<S, E, Q> {
  final View<S, E> _view;
  final EphemeralViewRepository<E, Q> _repository;

  _EphemeralView({
    required View<S, E> view,
    required EphemeralViewRepository<E, Q> repository,
  }) : _view = view,
       _repository = repository;

  @override
  Evolve<S, E> get evolve => _view.evolve;

  @override
  S get initialState => _view.initialState;

  @override
  Stream<E> fetchEvents(Q query) => _repository.fetchEvents(query);

  @override
  Future<S> handle(Q query) {
    return fetchEvents(
      query,
    ).fold(initialState, (state, event) => computeNewState(state, event));
  }
}

/// Ephemeral View constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it cleanly with composition.
///
/// - `S`: Ephemeral View state of type `S`
/// - `E`: Events of type `E` that are used internally to build or fold new
///   state
/// - `Q`: Identifier of type `Q`
/// - `view`: a view component of type [View]`<S, E>`
/// - `ephemeralViewRepository`: interface for fetching events for `Q`;
///   dependency by delegation
///
/// Returns an object of type [EphemeralView]`<S, E, Q>`.
///
/// Ported to Dart by github user `@dclimber`, based on the original Kotlin
/// design by Domenic Cassisi.
EphemeralView<S, E, Q> createEphemeralView<S, E, Q>({
  required View<S, E> view,
  required EphemeralViewRepository<E, Q> ephemeralViewRepository,
}) {
  return _EphemeralView(view: view, repository: ephemeralViewRepository);
}
