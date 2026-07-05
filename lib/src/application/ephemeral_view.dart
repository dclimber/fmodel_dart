import 'ephemeral_view_repository.dart';
import '../domain/function_types.dart';
import '../domain/view.dart';
import 'function_types.dart';

/// Handles queries by folding fetched events into transient state.
///
/// [EphemeralView] extends [ViewStateComputation] and
/// [EphemeralViewRepository].
///
/// - `S`: ephemeral view state type
/// - `E`: event type
/// - `Q`: query type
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

/// Creates an ephemeral view from a view and event-fetching repository.
EphemeralView<S, E, Q> createEphemeralView<S, E, Q>({
  required View<S, E> view,
  required EphemeralViewRepository<E, Q> ephemeralViewRepository,
}) {
  return _EphemeralView(view: view, repository: ephemeralViewRepository);
}
