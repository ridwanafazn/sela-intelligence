/// Encrypted cache for successful GET responses.
///
/// The native implementation stores JSON in the SQLCipher database. Web and
/// tests use an in-memory implementation, and web keeps the cache unavailable
/// so journal content is never written to plain browser storage.
abstract class ReadCache {
  bool get available;

  Future<void> initialize();

  Future<Object?> getCachedResponse(String key);

  Future<void> putCachedResponse(String key, Object payload);

  Future<void> clearReadCache();
}
