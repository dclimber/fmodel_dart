import 'metadata.dart';

/// Stores and retrieves materialized-view state.
///
/// - `E`: event type
/// - `S`: state type
/// - `M`: metadata type
abstract interface class ViewStateRepository<E, S, M> {
  /// Returns the current state affected by [event], or `null`.
  Future<S?> fetchState(E event);

  /// Returns the current state affected by [event] and its metadata.
  Future<(S?, M)> fetchStateWithMetadata(E event);

  /// Persists [state] and returns the saved state.
  Future<S> save(S state);

  /// Persists [state] with [metadata] and returns saved metadata.
  Future<(S, M)> saveWithMetadata(S state, M metadata);
}

/// Default metadata behavior for [ViewStateRepository].
mixin ViewStateRepositoryDefaults<E, S>
    implements ViewStateRepository<E, S, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  /// Returns [fetchState] with empty metadata.
  @override
  Future<(S?, NoMetadata)> fetchStateWithMetadata(E event) async {
    return (await fetchState(event), emptyMetadata);
  }

  /// Saves [state] and returns empty metadata.
  @override
  Future<(S, NoMetadata)> saveWithMetadata(S state, NoMetadata metadata) async {
    return (await save(state), emptyMetadata);
  }
}

/// Stores and retrieves materialized-view state with optimistic locking.
///
/// The repository returns the version of fetched state. Saves can use that
/// version to reject updates when the stored state changed concurrently.
///
/// - `E`: event type
/// - `S`: state type
/// - `V`: version type
/// - `M`: metadata type
abstract interface class ViewStateLockingRepository<E, S, V, M> {
  /// Returns the current state affected by [event] and its version.
  Future<(S?, V?)> fetchState(E event);

  /// Returns the current state, version, and metadata for [event].
  Future<(S?, V?, M)> fetchStateWithMetadata(E event);

  /// Persists [state] if [currentStateVersion] still matches storage.
  Future<(S, V)> save(S state, V? currentStateVersion);

  /// Persists [state] with [metadata] if the version still matches storage.
  Future<(S, V, M)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    M metadata,
  );
}

/// Default metadata behavior for [ViewStateLockingRepository].
mixin ViewStateLockingRepositoryDefaults<E, S, V>
    implements ViewStateLockingRepository<E, S, V, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  /// Returns [fetchState] with empty metadata.
  @override
  Future<(S?, V?, NoMetadata)> fetchStateWithMetadata(E event) async {
    var (state, version) = await fetchState(event);
    return (state, version, emptyMetadata);
  }

  /// Saves [state] and returns empty metadata.
  @override
  Future<(S, V, NoMetadata)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    NoMetadata metadata,
  ) async {
    var (savedState, savedVersion) = await save(state, currentStateVersion);
    return (savedState, savedVersion, emptyMetadata);
  }
}

/// Stores materialized-view state with optimistic locking and deduplication.
///
/// The repository uses [SV] to guard concurrent state updates and [EV] to
/// reject duplicate events, which is useful for at-least-once delivery.
///
/// - `E`: event type
/// - `S`: state type
/// - `EV`: event version type
/// - `SV`: state version type
/// - `M`: metadata type
abstract interface class ViewStateLockingDeduplicationRepository<
  E,
  S,
  EV,
  SV,
  M
> {
  /// Returns the current state affected by [event] and its state version.
  Future<(S?, SV?)> fetchState(E event);

  /// Returns the current state, state version, and metadata for [event].
  Future<(S?, SV?, M)> fetchStateWithMetadata(E event);

  /// Persists [state] if the state and event versions are acceptable.
  Future<(S, SV)> save(S state, EV eventVersion, SV? currentStateVersion);

  /// Persists [state] with [metadata] when versions are acceptable.
  Future<(S, SV, M)> saveWithMetadata(
    S state,
    EV eventVersion,
    SV? currentStateVersion,
    M metadata,
  );
}

/// Default metadata behavior for [ViewStateLockingDeduplicationRepository].
mixin ViewStateLockingDeduplicationRepositoryDefaults<E, S, EV, SV>
    implements
        ViewStateLockingDeduplicationRepository<E, S, EV, SV, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  /// Returns [fetchState] with empty metadata.
  @override
  Future<(S?, SV?, NoMetadata)> fetchStateWithMetadata(E event) async {
    var (state, stateVersion) = await fetchState(event);
    return (state, stateVersion, emptyMetadata);
  }

  /// Saves [state] and returns empty metadata.
  @override
  Future<(S, SV, NoMetadata)> saveWithMetadata(
    S state,
    EV eventVersion,
    SV? currentStateVersion,
    NoMetadata metadata,
  ) async {
    var (savedState, stateVersion) = await save(
      state,
      eventVersion,
      currentStateVersion,
    );
    return (savedState, stateVersion, emptyMetadata);
  }
}
