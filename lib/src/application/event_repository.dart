import 'metadata.dart';

/// Stores and retrieves event streams for event-sourced aggregates.
///
/// - `C`: command type
/// - `E`: event type
/// - `CM`: command metadata type
/// - `EM`: event metadata type
abstract interface class EventRepository<C, E, CM, EM> {
  /// Returns the event stream associated with [command].
  Stream<E> fetchEvents(C command);

  /// Returns the event stream associated with [command], together with
  /// metadata for each event.
  ///
  /// Default behavior wraps [fetchEvents] and attaches empty metadata.
  Stream<(E, EM)> fetchEventsWithMetadata(C command);

  /// Persists [events] and returns the newly saved event stream.
  Stream<E> save(Stream<E> events);

  /// Persists [events] with [metadata] and returns the newly saved event
  /// stream together with metadata for each event.
  ///
  /// Default behavior delegates to [save] and attaches empty metadata.
  Stream<(E, EM)> saveWithMetadata(Stream<E> events, CM metadata);
}

/// Default implementation of metadata-related methods for [EventRepository].
mixin EventRepositoryDefaults<C, E>
    implements EventRepository<C, E, NoMetadata, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  @override
  Stream<(E, NoMetadata)> fetchEventsWithMetadata(C command) {
    return fetchEvents(command).map((event) => (event, emptyMetadata));
  }

  @override
  Stream<(E, NoMetadata)> saveWithMetadata(
    Stream<E> events,
    NoMetadata metadata,
  ) {
    return save(events).map((event) => (event, emptyMetadata));
  }
}

/// Returns the version associated with an event.
typedef LatestVersionProvider<E, V> = V? Function(E event);

/// Fetches events with their storage versions.
typedef FetchEventsLocking<C, E, V> = Stream<(E, V)> Function(C command);

/// Saves events using a provider for the latest expected version.
typedef SaveEventsWithProvider<E, V> =
    Stream<(E, V)> Function(
      Stream<E> events,
      LatestVersionProvider<E, V> latestVersionProvider,
    );

/// Saves events using an explicit latest expected version.
typedef SaveEventsAtVersion<E, V> =
    Stream<(E, V)> Function(Stream<E> events, V? latestVersion);

/// Stores and retrieves event streams with optimistic locking.
///
/// If you fetch an event from storage, the application records the version
/// number of that event. You can save new events only if the version number in
/// storage has not changed. If there is a version mismatch, it means that
/// someone else has added another event before you did.
///
/// - `C`: command type
/// - `E`: event type
/// - `V`: version type
/// - `CM`: command metadata type
/// - `EM`: event metadata type
abstract interface class EventLockingRepository<C, E, V, CM, EM> {
  /// Returns the event stream associated with [command], paired with versions.
  Stream<(E, V)> fetchEvents(C command);

  /// Returns the event stream associated with [command], paired with versions
  /// and metadata.
  ///
  /// Default behavior wraps [fetchEvents] and attaches empty metadata.
  Stream<(E, V, EM)> fetchEventsWithMetadata(C command);

  /// The latest event stream version provider.
  LatestVersionProvider<E, V> get latestVersionProvider;

  /// Persists [events] using [latestVersionProvider] and returns the newly
  /// saved event stream paired with versions.
  Stream<(E, V)> save(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
  );

  /// Persists [events] using [latestVersionProvider] and returns the newly
  /// saved event stream paired with versions and metadata.
  ///
  /// Default behavior delegates to [save] and attaches empty metadata.
  Stream<(E, V, EM)> saveWithMetadata(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
    CM metadata,
  );

  /// Persists [events] using the explicit [latestVersion] and returns the newly
  /// saved event stream paired with versions.
  Stream<(E, V)> saveAtVersion(Stream<E> events, V? latestVersion);

  /// Persists [events] using the explicit [latestVersion] and returns the newly
  /// saved event stream paired with versions and metadata.
  ///
  /// Default behavior delegates to [saveAtVersion] and attaches empty metadata.
  Stream<(E, V, EM)> saveAtVersionWithMetadata(
    Stream<E> events,
    V? latestVersion,
    CM metadata,
  );
}

/// Default implementation of metadata-related methods for
/// [EventLockingRepository].
mixin EventLockingRepositoryDefaults<C, E, V>
    implements EventLockingRepository<C, E, V, NoMetadata, NoMetadata> {
  /// Empty metadata returned by default metadata methods.
  NoMetadata get emptyMetadata => noMetadata;

  @override
  Stream<(E, V, NoMetadata)> fetchEventsWithMetadata(C command) {
    return fetchEvents(command).map(
      (eventAndVersion) =>
          (eventAndVersion.$1, eventAndVersion.$2, emptyMetadata),
    );
  }

  @override
  Stream<(E, V, NoMetadata)> saveWithMetadata(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
    NoMetadata metadata,
  ) {
    return save(events, latestVersionProvider).map(
      (eventAndVersion) =>
          (eventAndVersion.$1, eventAndVersion.$2, emptyMetadata),
    );
  }

  @override
  Stream<(E, V, NoMetadata)> saveAtVersionWithMetadata(
    Stream<E> events,
    V? latestVersion,
    NoMetadata metadata,
  ) {
    return saveAtVersion(events, latestVersion).map(
      (eventAndVersion) =>
          (eventAndVersion.$1, eventAndVersion.$2, emptyMetadata),
    );
  }
}

final class _EventLockingRepository<C, E, V>
    with EventLockingRepositoryDefaults<C, E, V>
    implements EventLockingRepository<C, E, V, NoMetadata, NoMetadata> {
  _EventLockingRepository({
    required FetchEventsLocking<C, E, V> fetchEvents,
    required LatestVersionProvider<E, V> latestVersionProvider,
    required SaveEventsWithProvider<E, V> save,
    required SaveEventsAtVersion<E, V> saveAtVersion,
  }) : _fetchEvents = fetchEvents,
       _latestVersionProvider = latestVersionProvider,
       _save = save,
       _saveAtVersion = saveAtVersion;

  final FetchEventsLocking<C, E, V> _fetchEvents;
  final LatestVersionProvider<E, V> _latestVersionProvider;
  final SaveEventsWithProvider<E, V> _save;
  final SaveEventsAtVersion<E, V> _saveAtVersion;

  @override
  Stream<(E, V)> fetchEvents(C command) => _fetchEvents(command);

  @override
  LatestVersionProvider<E, V> get latestVersionProvider =>
      _latestVersionProvider;

  @override
  Stream<(E, V)> save(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
  ) => _save(events, latestVersionProvider);

  @override
  Stream<(E, V)> saveAtVersion(Stream<E> events, V? latestVersion) =>
      _saveAtVersion(events, latestVersion);
}

/// Creates an [EventLockingRepository] from storage functions.
EventLockingRepository<C, E, V, NoMetadata, NoMetadata>
createEventLockingRepository<C, E, V>({
  required FetchEventsLocking<C, E, V> fetchEvents,
  required LatestVersionProvider<E, V> latestVersionProvider,
  required SaveEventsWithProvider<E, V> save,
  required SaveEventsAtVersion<E, V> saveAtVersion,
}) {
  return _EventLockingRepository(
    fetchEvents: fetchEvents,
    latestVersionProvider: latestVersionProvider,
    save: save,
    saveAtVersion: saveAtVersion,
  );
}
