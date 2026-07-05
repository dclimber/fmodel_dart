/// Repository contract for resolving a query into a stream of events.
///
/// - `E`: event type
/// - `Q`: query type
abstract interface class EphemeralViewRepository<E, Q> {
  /// Returns the event stream associated with [query].
  Stream<E> fetchEvents(Q query);
}
