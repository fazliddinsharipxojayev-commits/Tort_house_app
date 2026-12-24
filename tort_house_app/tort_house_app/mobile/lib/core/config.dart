/// Ilova sozlamalari.
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static bool get hasBackend => apiBaseUrl.trim().isNotEmpty;

  /// Karta serveriga yuboriladigan ilova nomi (OpenStreetMap qoidasi talab qiladi).
  static const packageName = 'uz.torthouse.app';
}
