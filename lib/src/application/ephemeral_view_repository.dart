/// Repository contract for resolving a query into a stream of events.
///
/// - `E`: event type
/// - `Q`: query type
///
/// Original author: Domenic Cassisi (fmodel Kotlin)
/// Ported by Dastan Abdrakhmanov
abstract interface class EphemeralViewRepository<E, Q> {
  /// Returns the event stream associated with [query].
  Stream<E> fetchEvents(Q query);
}

/// Alternative:
/// `typedef EphemeralViewRepository<E, Q> = Stream<E> Function(Q query);`
