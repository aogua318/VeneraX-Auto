/// Fork-wide identity constants and feature switches for VeneraX Auto.
abstract final class ForkConfig {
  static const appName = 'VeneraX Auto';

  /// Upstream update checks target the official package/signature and must not
  /// download or offer upstream builds in this fork.
  static const appUpdateCheckEnabled = false;
}
