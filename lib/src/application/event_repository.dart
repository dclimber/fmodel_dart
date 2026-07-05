import 'metadata.dart';

/// Event repository contract.
///
/// - `C`: command type
/// - `E`: event type
/// - `CM`: command metadata type
/// - `EM`: event metadata type
///
/// Original author: Ivan Dugalic (`@idugalic`)
/// Ported to Dart by github user `@dclimber`
abstract interface class EventRepository<C, E, CM, EM> {
  /// Returns the event stream associated with [command].
  Stream<E> fetchEvents(C command);

  /// Returns the event stream associated with [command], together with
  /// metadata for each event.
  ///
  /// Default behavior wraps [fetchEvents] and attaches empty metadata.
  Stream<(E, EM)> fetchEventsWithMetaData(C command);

  /// Persists [events] and returns the newly saved event stream.
  Stream<E> save(Stream<E> events);

  /// Persists [events] with [metaData] and returns the newly saved event
  /// stream together with metadata for each event.
  ///
  /// Default behavior delegates to [save] and attaches empty metadata.
  Stream<(E, EM)> saveWithMetaData(Stream<E> events, CM metaData);
}

/// Default implementation of metadata-related methods for [EventRepository].
mixin EventRepositoryDefaults<C, E>
    implements EventRepository<C, E, NoMetaData, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  @override
  Stream<(E, NoMetaData)> fetchEventsWithMetaData(C command) {
    return fetchEvents(command).map((event) => (event, emptyMetaData));
  }

  @override
  Stream<(E, NoMetaData)> saveWithMetaData(
    Stream<E> events,
    NoMetaData metaData,
  ) {
    return save(events).map((event) => (event, emptyMetaData));
  }
}

/// A type alias for the version provider function.
///
/// It provides the version of the last event in the stream.
typedef LatestVersionProvider<E, V> = V? Function(E event);

/// Function type for fetching events with versions.
typedef FetchEventsLocking<C, E, V> = Stream<(E, V)> Function(C command);

/// Function type for saving events using a latest-version provider.
typedef SaveEventsWithProvider<E, V> =
    Stream<(E, V)> Function(
      Stream<E> events,
      LatestVersionProvider<E, V> latestVersionProvider,
    );

/// Function type for saving events using an explicit latest version.
typedef SaveEventsAtVersion<E, V> =
    Stream<(E, V)> Function(Stream<E> events, V? latestVersion);

/// Event locking repository contract.
///
/// Explicitly enables `optimistic locking`.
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
///
/// Original author: Ivan Dugalic (`@idugalic`)
/// Ported to Dart by github user `@dclimber`.
abstract interface class EventLockingRepository<C, E, V, CM, EM> {
  /// Returns the event stream associated with [command], paired with versions.
  Stream<(E, V)> fetchEvents(C command);

  /// Returns the event stream associated with [command], paired with versions
  /// and metadata.
  ///
  /// Default behavior wraps [fetchEvents] and attaches empty metadata.
  Stream<(E, V, EM)> fetchEventsWithMetaData(C command);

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
  Stream<(E, V, EM)> saveWithMetaData(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
    CM metaData,
  );

  /// Persists [events] using the explicit [latestVersion] and returns the newly
  /// saved event stream paired with versions.
  Stream<(E, V)> saveAtVersion(Stream<E> events, V? latestVersion);

  /// Persists [events] using the explicit [latestVersion] and returns the newly
  /// saved event stream paired with versions and metadata.
  ///
  /// Default behavior delegates to [saveAtVersion] and attaches empty metadata.
  Stream<(E, V, EM)> saveAtVersionWithMetaData(
    Stream<E> events,
    V? latestVersion,
    CM metaData,
  );
}

/// Default implementation of metadata-related methods for
/// [EventLockingRepository].
mixin EventLockingRepositoryDefaults<C, E, V>
    implements EventLockingRepository<C, E, V, NoMetaData, NoMetaData> {
  /// Empty metadata returned by default metadata methods.
  NoMetaData get emptyMetaData => noMetaData;

  @override
  Stream<(E, V, NoMetaData)> fetchEventsWithMetaData(C command) {
    return fetchEvents(command).map(
      (eventAndVersion) =>
          (eventAndVersion.$1, eventAndVersion.$2, emptyMetaData),
    );
  }

  @override
  Stream<(E, V, NoMetaData)> saveWithMetaData(
    Stream<E> events,
    LatestVersionProvider<E, V> latestVersionProvider,
    NoMetaData metaData,
  ) {
    return save(events, latestVersionProvider).map(
      (eventAndVersion) =>
          (eventAndVersion.$1, eventAndVersion.$2, emptyMetaData),
    );
  }

  @override
  Stream<(E, V, NoMetaData)> saveAtVersionWithMetaData(
    Stream<E> events,
    V? latestVersion,
    NoMetaData metaData,
  ) {
    return saveAtVersion(events, latestVersion).map(
      (eventAndVersion) =>
          (eventAndVersion.$1, eventAndVersion.$2, emptyMetaData),
    );
  }
}

final class _EventLockingRepository<C, E, V>
    with EventLockingRepositoryDefaults<C, E, V>
    implements EventLockingRepository<C, E, V, NoMetaData, NoMetaData> {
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

/// Event locking repository constructor-like function.
///
/// The Delegation pattern has proven to be a good alternative to
/// implementation inheritance, and Dart supports it cleanly with composition.
///
/// - `C`: command type
/// - `E`: event type
/// - `V`: version type
///
/// Returns an object of type [EventLockingRepository]`<C, E, V>`.
EventLockingRepository<C, E, V, NoMetaData, NoMetaData>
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
