class CacheMetadata {
  const CacheMetadata({
    required this.userId,
    required this.resourceKey,
    required this.lastSuccessfulFetch,
  });

  final String userId;
  final String resourceKey;
  final DateTime lastSuccessfulFetch;

  factory CacheMetadata.fromJson(Map<String, dynamic> json) {
    return CacheMetadata(
      userId: json['userId'] as String,
      resourceKey: json['resourceKey'] as String,
      lastSuccessfulFetch: DateTime.parse(json['lastSuccessfulFetch'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'resourceKey': resourceKey,
        'lastSuccessfulFetch': lastSuccessfulFetch.toUtc().toIso8601String(),
      };
}

class CachedResource<T> {
  const CachedResource({
    required this.data,
    required this.metadata,
  });

  final T data;
  final CacheMetadata metadata;
}
