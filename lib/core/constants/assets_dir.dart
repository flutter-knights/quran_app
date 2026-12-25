abstract class AssetsDir {
  static String iconsDir(String iconName) => 'assets/icons/$iconName';
  static String licence(String fileName) => 'assets/licenses/$fileName';
  static String jsonDir(String jsonName) => 'assets/json/$jsonName';
  static String mushafPage(int page) =>
      'assets/mushaf/pages/page_${page.toString().padLeft(3, '0')}.webp';
  static String mushafPageAccent(int page) =>
      'assets/mushaf/pages/page_${page.toString().padLeft(3, '0')}_accent.webp';
}
