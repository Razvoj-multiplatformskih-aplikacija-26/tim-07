import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('red čeka 2, 4, 8, 16 i 32 sekunde, pa svakih 60', () {
    expect([for (var failures = 1; failures <= 8; failures++) retryDelay(failures).inSeconds], [
      2,
      4,
      8,
      16,
      32,
      60,
      60,
      60,
    ]);
  });

  test('ni posle mnogo neuspeha razmak ne prelazi minut', () {
    expect(retryDelay(1000), longestRetryDelay);
    expect(retryDelay(0), firstRetryDelay);
  });
}
