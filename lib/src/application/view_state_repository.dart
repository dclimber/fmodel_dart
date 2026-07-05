import 'metadata.dart';

/// View state repository interface.
///
/// - `E`: event type
/// - `S`: State type
/// - `M`: metadata type
///
/// Original author: author Иван Дугалић / Ivan Dugalic / @idugalic
/// Ported to Dart by Dastan Abdrakhmanov / @dclimber
abstract interface class ViewStateRepository<E, S, M> {
  /// Fetch state.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the state of type `S`, or `null`.
  Future<S?> fetchState(E event);

  /// Fetch state and metadata.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the record of current state `S?` and metadata of type `M`.
  Future<(S?, M)> fetchStateWithMetaData(E event);

  /// Save state.
  ///
  /// - `state`: state of type `S`
  ///
  /// Returns the newly saved state of type `S`.
  Future<S> save(S state);

  /// Save state and metadata.
  ///
  /// - `state`: state of type `S`
  /// - `metadata`: metadata of type `M`
  ///
  /// Returns the newly saved state and metadata as `(S, M)`.
  Future<(S, M)> saveWithMetaData(S state, M metaData);
}

/// Default implementation of two methods for ViewStateRepository
mixin ViewStateRepositoryDefaults<E, S>
    implements ViewStateRepository<E, S, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  /// Fetch state and metadata.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the record of current state `S?` and empty metadata.
  @override
  Future<(S?, NoMetaData)> fetchStateWithMetaData(E event) async {
    return (await fetchState(event), emptyMetaData);
  }

  /// Save state and metadata.
  ///
  /// - `state`: state of type `S`
  /// - `metadata`: empty metadata
  ///
  /// Returns the newly saved state and empty metadata.
  @override
  Future<(S, NoMetaData)> saveWithMetaData(S state, NoMetaData metaData) async {
    return (await save(state), emptyMetaData);
  }
}

/// View state locking repository interface.
///
/// Explicitly enables `optimistic locking` mechanism.
///
/// If you fetch an item/state from a storage, the application records the `version`
/// number of that item. You can update/save the item/state, but only if the `version`
/// number in the storage has not changed. If there is a `version` mismatch, it
/// means that someone else has modified the item/state before you did.
/// - `E`: event type
/// - `S`: State type
/// - `V`: Version type
/// - `M`: metadata type
///
/// Original author: author Иван Дугалић / Ivan Dugalic / @idugalic
/// Ported to Dart by Dastan Abdrakhmanov / @dclimber
abstract interface class ViewStateLockingRepository<E, S, V, M> {
  /// Fetch state and version.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns a Record of current State/`S` and current Version `V`.
  Future<(S?, V?)> fetchState(E event);

  /// Fetch state, version and metadata.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the record of current state `S`, current Version `V` and metadata
  /// of type `M`.
  Future<(S?, V?, M)> fetchStateWithMetaData(E event);

  /// Save state.
  ///
  /// You can update/save the item/state, but only if the `version` number in the
  /// storage has not changed.
  ///
  /// - `state`: state of type `S`
  /// - `currentStateVersion`: current State version of type `V`
  ///
  /// Returns the newly saved state of type (`S`, `V`).
  Future<(S, V)> save(S state, V? currentStateVersion);

  /// Save state and metadata.
  ///
  /// You can update/save the item/state, but only if the `version` number in the
  /// storage has not changed.
  ///
  /// - `state`: state of type `S`
  /// - `currentStateVersion`: current State version of type `V?`
  /// - `metadata`: metadata of type `M`
  ///
  /// Returns the newly saved state and metadata as `(S, V, M)`.
  Future<(S, V, M)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    M metaData,
  );
}

/// Default implementation of two methods for ViewStateLockingRepository
mixin ViewStateLockingRepositoryDefaults<E, S, V>
    implements ViewStateLockingRepository<E, S, V, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  /// Fetch state, version and metadata.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the record of current state `S`, current Version `V` and empty
  /// metadata.
  @override
  Future<(S?, V?, NoMetaData)> fetchStateWithMetaData(E event) async {
    var (state, version) = await fetchState(event);
    return (state, version, emptyMetaData);
  }

  /// Save state and metadata.
  ///
  /// You can update/save the item/state, but only if the `version` number in the
  /// storage has not changed.
  ///
  /// - `state`: state of type `S`
  /// - `currentStateVersion`: current State version of type `V?`
  /// - `metadata`: empty metadata
  ///
  /// Returns the newly saved state and empty metadata.
  @override
  Future<(S, V, NoMetaData)> saveWithMetaData(
    S state,
    V? currentStateVersion,
    NoMetaData metaData,
  ) async {
    var (savedState, savedVersion) = await save(state, currentStateVersion);
    return (savedState, savedVersion, emptyMetaData);
  }
}

/// View state locking deduplication repository interface.
///
/// Explicitly enables `optimistic locking` mechanism.
///
/// If you fetch an item/state from a storage, the application records the `version`
/// number of that item. You can update/save the item/state, but only if the `version`
/// number in the storage has not changed. If there is a `version` mismatch, it
/// means  that someone else has modified the item/state before you did. Use Event Version to implement `deduplication` and `optimistic locking` together. 'At Least Once`
/// delivery guaranty is a reality in distributed systems, and you can consider
/// `deduplication` or `idempotency`
///
/// - `E`: event type
/// - `S`: State type
/// - `EV`: Event Version type
/// - `SV`: State Version type
/// - `M`: metadata type
///
/// Original author: author Иван Дугалић / Ivan Dugalic / @idugalic
/// Ported to Dart by Dastan Abdrakhmanov / @dclimber
abstract interface class ViewStateLockingDeduplicationRepository<
  E,
  S,
  EV,
  SV,
  M
> {
  /// Fetch state and version.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns a Record of current State/`S` and current State Version `SV`.
  Future<(S?, SV?)> fetchState(E event);

  /// Fetch state, version and metadata.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the record of current state `S`, current State Version `SV` and
  /// metadata of type `M`.
  Future<(S?, SV?, M)> fetchStateWithMetaData(E event);

  /// Save state.
  ///
  /// You can update/save the item/state, but only if the `version` number in the
  /// storage has not changed or you have not seen the `eventVersion` so far.
  ///
  /// - `state`: state of type `S`
  /// - `currentStateVersion`: current State version of type `V`
  ///
  /// Returns the newly saved state of type (`S`, `SV`).
  Future<(S, SV)> save(S state, EV eventVersion, SV? currentStateVersion);

  /// Save state and metadata.
  ///
  /// You can update/save the item/state, but only if the `version` number in the
  /// storage has not changed or you have not seen the `eventVersion` so far.
  ///
  /// - `state`: state of type `S`
  /// - `eventVersion`: event Version
  /// - `currentStateVersion`: current State version of type `V?`
  /// - `metadata`: metadata of type `M`
  ///
  /// Returns the newly saved state and metadata as `(S, SV, M)`.
  Future<(S, SV, M)> saveWithMetaData(
    S state,
    EV eventVersion,
    SV? currentStateVersion,
    M metaData,
  );
}

/// Default implementation of two methods for
/// ViewStateLockingDeduplicationRepository
mixin ViewStateLockingDeduplicationRepositoryDefaults<E, S, EV, SV>
    implements
        ViewStateLockingDeduplicationRepository<E, S, EV, SV, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  /// Fetch state, version and metadata.
  ///
  /// - `event`: event of type `E`
  ///
  /// Returns the record of current state `S`, current State Version `SV` and
  /// empty metadata.
  @override
  Future<(S?, SV?, NoMetaData)> fetchStateWithMetaData(E event) async {
    var (state, stateVersion) = await fetchState(event);
    return (state, stateVersion, emptyMetaData);
  }

  /// Save state and metadata.
  ///
  /// You can update/save the item/state, but only if the `version` number in the
  /// storage has not changed or you have not seen the `eventVersion` so far.
  ///
  /// - `state`: state of type `S`
  /// - `eventVersion`: event version
  /// - `currentStateVersion`: current State version of type `V?`
  /// - `metadata`: empty metadata
  ///
  /// Returns the newly saved state and empty metadata.
  @override
  Future<(S, SV, NoMetaData)> saveWithMetaData(
    S state,
    EV eventVersion,
    SV? currentStateVersion,
    NoMetaData metaData,
  ) async {
    var (savedState, stateVersion) = await save(
      state,
      eventVersion,
      currentStateVersion,
    );
    return (savedState, stateVersion, emptyMetaData);
  }
}
