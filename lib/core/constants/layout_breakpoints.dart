/// Responsive layout constants used across Windows, macOS, iOS, and Android.
abstract final class LayoutBreakpoints {
  /// Screens >= 840px render the warm editorial Desktop Sidebar.
  /// Screens < 840px render the uncluttered Mobile Bottom Navigation bar.
  static const double desktopSidebar = 840.0;

  /// Two-column card grid breakpoint inside the main reading canvas.
  static const double twoColumnGrid = 640.0;

  /// Maximum editorial reading width so wide desktop monitors never feel stretched.
  static const double maxReadingCanvas = 920.0;
}
