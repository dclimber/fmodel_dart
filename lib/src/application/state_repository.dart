import 'metadata.dart';

/// State repository interface.
///
/// - `C`: command type
/// - `S`: state type
/// - `CM`: command metadata type
/// - `SM`: state metadata type
///
/// Original author: Иван Дугалић / Ivan Dugalic / @idugalic
/// Ported to Dart by Dastan Abdrakhmanov / @dclimber
abstract interface class StateRepository<C, S, CM, SM> {
  /// Fetch state.
  ///
  /// - `command`: command of type `C`
  ///
  /// Returns the state of type `S`, or `null`.
  Future<S?> fetchState(C command);

  /// Fetch state and metadata.
  ///
  /// - `command`: command of type `C`
  ///
  /// Returns the record of current state `S?` and metadata of type `SM`.
  Future<(S?, SM)> fetchStateWithMetaData(C command);

  /// Save state.
  ///
  /// - `state`: state of type `S`
  ///
  /// Returns the newly saved state of type `S`.
  Future<S> save(S state);

  /// Save state and metadata.
  ///
  /// - `state`: state of type `S`
  /// - `metaData`: metadata of type `CM`
  ///
  /// Returns the newly saved state and metadata as `(S, SM)`.
  Future<(S, SM)> saveWithMetaData(S state, CM metaData);
}

/// Default implementation of two methods for [StateRepository].
mixin StateRepositoryDefaults<C, S>
    implements StateRepository<C, S, NoMetaData, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  @override
  Future<(S?, NoMetaData)> fetchStateWithMetaData(C command) async {
    return (await fetchState(command), emptyMetaData);
  }

  @override
  Future<(S, NoMetaData)> saveWithMetaData(S state, NoMetaData metaData) async {
    return (await save(state), emptyMetaData);
  }
}

/// State locking repository interface.
///
/// Explicitly enables `optimistic locking` mechanism.
///
/// If you fetch an item/state from storage, the application records the
/// `version` number of that item. You can update/save the item/state, but only
/// if the `version` number in the storage has not changed. If there is a
/// `version` mismatch, it means that someone else has modified the item/state
/// before you did.
///
/// - `C`: command type
/// - `S`: state type
/// - `V`: version type
/// - `CM`: command metadata type
/// - `SM`: state metadata type
///
/// Original author: Иван Дугалић / Ivan Dugalic / @idugalic
/// Ported to Dart by Dastan Abdrakhmanov / @dclimber
abstract interface class StateLockingRepository<C, S, V, CM, SM> {
  /// Fetch state and version.
  ///
  /// - `command`: command of type `C`
  ///
  /// Returns a record of current state `S?` and current version `V?`.
  Future<(S?, V?)> fetchState(C command);

  /// Fetch state, version and metadata.
  ///
  /// - `command`: command of type `C`
  ///
  /// Returns the record of current state `S?`, current version `V?`, and
  /// metadata of type `SM`.
  Future<(S?, V?, SM)> fetchStateWithMetaData(C command);

  /// Save state.
  ///
  /// You can update/save the item/state, but only if the `version` number in
  /// the storage has not changed.
  ///
  /// - `state`: state of type `S`
  /// - `currentStateVersion`: current state version of type `V?`
  ///
  /// Returns the newly saved state and version as `(S, V)`.
  Future<(S, V)> save(S state, V? currentStateVersion);

  /// Save state and metadata.
  ///
  /// You can update/save the item/state, but only if the `version` number in
  /// the storage has not changed.
  ///
  /// - `state`: state of type `S`
  /// - `currentStateVersion`: current state version of type `V?`
  /// - `metaData`: metadata of type `CM`
  ///
  /// Returns the newly saved state and metadata as `(S, V, SM)`.
  Future<(S, V, SM)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    CM metaData,
  );
}

/// Default implementation of two methods for [StateLockingRepository].
mixin StateLockingRepositoryDefaults<C, S, V>
    implements StateLockingRepository<C, S, V, NoMetaData, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  @override
  Future<(S?, V?, NoMetaData)> fetchStateWithMetaData(C command) async {
    final (state, version) = await fetchState(command);
    return (state, version, emptyMetaData);
  }

  @override
  Future<(S, V, NoMetaData)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    NoMetaData metaData,
  ) async {
    final (savedState, savedVersion) = await save(state, currentStateVersion);
    return (savedState, savedVersion, emptyMetaData);
  }
}
