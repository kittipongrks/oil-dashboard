/// Description of the latest-price cache stored on this device.
class CacheInfo {
  const CacheInfo({
    required this.hasCache,
    this.savedAt,
    required this.sizeBytes,
  });

  final bool hasCache;
  final DateTime? savedAt;
  final int sizeBytes;
}
