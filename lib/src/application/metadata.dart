/// Marker metadata type for APIs that do not use metadata.
final class NoMetaData {
  /// Creates empty metadata.
  const NoMetaData();
}

/// Empty metadata value for APIs that do not use metadata.
const noMetaData = NoMetaData();

/// Convenience metadata type for map-based integrations.
typedef MapMetaData = Map<String, Object>;
