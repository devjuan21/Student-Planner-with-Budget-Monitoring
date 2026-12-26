/// Base contract for feature repositories.
abstract interface class BaseRepository<T> {
  Future<List<T>> fetchAll();
}
