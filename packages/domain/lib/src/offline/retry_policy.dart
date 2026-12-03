const firstRetryDelay = Duration(seconds: 2);
const longestRetryDelay = Duration(seconds: 60);

Duration retryDelay(int failures) {
  if (failures <= 1) return firstRetryDelay;
  final seconds = firstRetryDelay.inSeconds << (failures - 1).clamp(0, 30);
  return seconds >= longestRetryDelay.inSeconds ? longestRetryDelay : Duration(seconds: seconds);
}
