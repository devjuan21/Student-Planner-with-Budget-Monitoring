/// Placeholder contract for future remote backend integration (e.g. Supabase).
///
/// No backend connection is configured in Stage 1.
abstract interface class RemoteDataSource {
  bool get isConfigured;
}

/// Default unconfigured remote data source used prior to backend setup.
class UnconfiguredRemoteDataSource implements RemoteDataSource {
  const UnconfiguredRemoteDataSource();

  @override
  bool get isConfigured => false;
}
