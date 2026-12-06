/// Single source of truth for the app's font families.
class AppFonts {
  AppFonts._();

  /// Titles, numbers, buttons, nav labels, chips.
  /// Must match `family: Poppins` in pubspec.yaml.
  static const String heading = 'Poppins';

  /// Sentences, descriptions, captions (also the app-wide default).
  /// Must match `family: Nunito` in pubspec.yaml.
  static const String body = 'Nunito';
}