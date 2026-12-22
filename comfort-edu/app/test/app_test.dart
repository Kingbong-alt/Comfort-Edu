import 'package:flutter_test/flutter_test.dart';
import 'package:comfort_edu/core/config.dart';

void main() {
  test('Uzbek UI stringlari to\'g\'ri', () {
    expect(AppStrings.home, 'Asosiy');
    expect(AppStrings.lessons, 'Darslar');
    expect(AppStrings.endLesson, 'Darsni yakunlash');
  });
}
