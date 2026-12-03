final class Synced<T> {
  final T value;
  final DateTime refreshedAt;

  const Synced(this.value, {required this.refreshedAt});
}
