/// Base service interface
abstract class BaseService {
  /// Initialize the service
  Future<void> initialize();

  /// Dispose resources
  void dispose();
}

