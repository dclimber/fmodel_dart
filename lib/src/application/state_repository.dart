import 'metadata.dart';

/// Stores and retrieves aggregate state for state-stored aggregates.
///
/// - `C`: command type
/// - `S`: state type
/// - `CM`: command metadata type
/// - `SM`: state metadata type
abstract interface class StateRepository<C, S, CM, SM> {
  /// Returns the state associated with [command], or `null`.
  Future<S?> fetchState(C command);

  /// Returns the state associated with [command] and its metadata.
  Future<(S?, SM)> fetchStateWithMetadata(C command);

  /// Persists [state] and returns the saved state.
  Future<S> save(S state);

  /// Persists [state] with [metadata] and returns state metadata.
  Future<(S, SM)> saveWithMetadata(S state, CM metadata);
}

/// Default metadata behavior for [StateRepository].
mixin StateRepositoryDefaults<C, S>
    implements StateRepository<C, S, NoMetadata, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  @override
  Future<(S?, NoMetadata)> fetchStateWithMetadata(C command) async {
    return (await fetchState(command), emptyMetadata);
  }

  @override
  Future<(S, NoMetadata)> saveWithMetadata(S state, NoMetadata metadata) async {
    return (await save(state), emptyMetadata);
  }
}

/// Stores and retrieves aggregate state with optimistic locking.
///
/// The repository returns the version of fetched state. Saves can use that
/// version to reject updates when the stored state changed concurrently.
///
/// - `C`: command type
/// - `S`: state type
/// - `V`: version type
/// - `CM`: command metadata type
/// - `SM`: state metadata type
abstract interface class StateLockingRepository<C, S, V, CM, SM> {
  /// Returns the state associated with [command] and its current version.
  Future<(S?, V?)> fetchState(C command);

  /// Returns the state, current version, and metadata for [command].
  Future<(S?, V?, SM)> fetchStateWithMetadata(C command);

  /// Persists [state] if [currentStateVersion] still matches storage.
  Future<(S, V)> save(S state, V? currentStateVersion);

  /// Persists [state] with [metadata] if the version still matches storage.
  Future<(S, V, SM)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    CM metadata,
  );
}

/// Default metadata behavior for [StateLockingRepository].
mixin StateLockingRepositoryDefaults<C, S, V>
    implements StateLockingRepository<C, S, V, NoMetadata, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  @override
  Future<(S?, V?, NoMetadata)> fetchStateWithMetadata(C command) async {
    final (state, version) = await fetchState(command);
    return (state, version, emptyMetadata);
  }

  @override
  Future<(S, V, NoMetadata)> saveWithMetadata(
    S state,
    V? currentStateVersion,
    NoMetadata metadata,
  ) async {
    final (savedState, savedVersion) = await save(state, currentStateVersion);
    return (savedState, savedVersion, emptyMetadata);
  }
}
