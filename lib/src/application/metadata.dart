/// Marker metadata type for APIs that do not use metadata.
final class NoMetadata {
  /// Creates empty metadata.
  const NoMetadata();
}

/// Empty metadata value for APIs that do not use metadata.
const noMetadata = NoMetadata();

/// Convenience metadata type for map-based integrations.
typedef MapMetadata = Map<String, Object>;
