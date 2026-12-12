import 'package:flutter/material.dart';

/// Export card models shared by the verse/day designers and the settings UI:
/// target sizes, visual themes, layer toggles and user-installed fonts.

/// Delivery sizes for exported cards.
///
/// The layout is designed on a fixed logical width ([baseWidth]) so the exact
/// output pixel size is `targetWidth`; the widget is rasterised with
/// `pixelRatio = targetWidth / baseWidth`, giving integer ratios.
enum ShareCardSize {
  square(label: 'مربع', targetWidth: 1080, targetHeight: 1080),
  portrait(label: '٤:٥', targetWidth: 1080, targetHeight: 1350),
  story(label: 'ستوري', targetWidth: 1080, targetHeight: 1920),
  wide(label: 'عريض', targetWidth: 1200, targetHeight: 675);

  const ShareCardSize({
    required this.label,
    required this.targetWidth,
    required this.targetHeight,
  });

  final String label;
  final int targetWidth;
  final int targetHeight;

  /// Logical design width shared by every card.
  static const double baseWidth = 360;

  double get width => baseWidth;

  double get height => baseWidth * targetHeight / targetWidth;

  double get pixelRatio => targetWidth / baseWidth;

  String get dimensionsLabel => '${_ar(targetWidth)}×${_ar(targetHeight)}';

  /// The capture ratio once multiplied by the chosen [resolution].
  double pixelRatioFor(ShareCardResolution resolution) =>
      pixelRatio * resolution.scale;

  /// The exact output dimensions for the chosen [resolution].
  String dimensionsLabelFor(ShareCardResolution resolution) =>
      '${_ar((targetWidth * resolution.scale).round())}×'
      '${_ar((targetHeight * resolution.scale).round())}';
}

/// Output resolution multipliers. The chosen [ShareCardSize] keeps its aspect
/// ratio while the exported pixel count grows, which is useful for printing or
/// zooming into details.
enum ShareCardResolution {
  standard(label: 'عادي', scale: 1, hint: 'مقاس الشاشة'),
  high(label: 'عالي', scale: 2, hint: 'دقة مضاعفة'),
  ultra(label: 'فائق', scale: 3, hint: 'مناسب للطباعة');

  const ShareCardResolution({
    required this.label,
    required this.scale,
    required this.hint,
  });

  final String label;
  final double scale;
  final String hint;
}

/// Decorative border styles.
enum ShareCardFrame { none, thin, double, corners, mihrab }

String _ar(int value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => c == '×' ? c : digits[int.parse(c)])
      .join();
}

/// A visual theme for an exported card.
class ShareCardTemplate {
  const ShareCardTemplate({
    required this.id,
    required this.title,
    required this.colors,
    required this.textColor,
    required this.accentColor,
    this.isDark = true,
    this.frame = ShareCardFrame.none,
    this.ornament = false,
  });

  final String id;
  final String title;

  /// Gradient stops; a single entry renders as a solid fill.
  final List<Color> colors;
  final Color textColor;
  final Color accentColor;
  final bool isDark;
  final ShareCardFrame frame;
  final bool ornament;

  LinearGradient gradient() => LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: colors,
  );
}

/// Built-in export themes. `app` is resolved from the active [ColorScheme].
const List<ShareCardTemplate> shareCardTemplates = [
  ShareCardTemplate(
    id: 'quranic',
    title: 'قرآني',
    colors: [Color(0xFF0B3D3A), Color(0xFF0F766E), Color(0xFF134E4A)],
    textColor: Color(0xFFF0FDFA),
    accentColor: Color(0xFF5EEAD4),
    ornament: true,
  ),
  ShareCardTemplate(
    id: 'night',
    title: 'ليلي',
    colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
    textColor: Color(0xFFF5F5F5),
    accentColor: Color(0xFF7FD1AE),
  ),
  ShareCardTemplate(
    id: 'day',
    title: 'نهاري',
    colors: [Color(0xFFFDFCFB), Color(0xFFE2D1C3)],
    textColor: Color(0xFF2B2B2B),
    accentColor: Color(0xFF8D6E63),
    isDark: false,
  ),
  ShareCardTemplate(
    id: 'emerald',
    title: 'زمردي',
    colors: [Color(0xFF093028), Color(0xFF237A57)],
    textColor: Color(0xFFEAFFF7),
    accentColor: Color(0xFF9BE7C4),
  ),
  ShareCardTemplate(
    id: 'gold',
    title: 'ذهبي',
    colors: [Color(0xFF1A1814), Color(0xFF3D3418)],
    textColor: Color(0xFFFBE9B7),
    accentColor: Color(0xFFE0B44A),
    ornament: true,
  ),
  ShareCardTemplate(
    id: 'paper',
    title: 'ورقي',
    colors: [Color(0xFFF3E9D2), Color(0xFFE8D8B0)],
    textColor: Color(0xFF3B3222),
    accentColor: Color(0xFF9C7B3B),
    isDark: false,
  ),
  ShareCardTemplate(
    id: 'mushaf',
    title: 'مصحفي',
    colors: [Color(0xFFFBF3E0), Color(0xFFF0E2C4)],
    textColor: Color(0xFF4A3B24),
    accentColor: Color(0xFFB08A3E),
    isDark: false,
    frame: ShareCardFrame.double,
    ornament: true,
  ),
  ShareCardTemplate(
    id: 'minimal',
    title: 'حدّ أدنى',
    colors: [Color(0xFFFFFFFF)],
    textColor: Color(0xFF1A1A1A),
    accentColor: Color(0xFF9E9E9E),
    isDark: false,
  ),
  ShareCardTemplate(
    id: 'amoled',
    title: 'أسود',
    colors: [Color(0xFF000000)],
    textColor: Color(0xFFEDEDED),
    accentColor: Color(0xFF6D6D6D),
  ),
  ShareCardTemplate(
    id: 'ink',
    title: 'حبر',
    colors: [Color(0xFFF5EFE0), Color(0xFFE9E0C9)],
    textColor: Color(0xFF2E2A20),
    accentColor: Color(0xFF6B5B3E),
    isDark: false,
    frame: ShareCardFrame.corners,
  ),
  ShareCardTemplate(
    id: 'aqua',
    title: 'مائي',
    colors: [Color(0xFF032B44), Color(0xFF046A8C), Color(0xFF0891B2)],
    textColor: Color(0xFFE0F7FA),
    accentColor: Color(0xFF67E8F9),
  ),
  ShareCardTemplate(
    id: 'app',
    title: 'سمة التطبيق',
    colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
    textColor: Color(0xFFFFFFFF),
    accentColor: Color(0xFF5EEAD4),
  ),
  ShareCardTemplate(
    id: 'royal',
    title: 'ملكي',
    colors: [Color(0xFF2E1065), Color(0xFF4C1D95), Color(0xFF6D28D9)],
    textColor: Color(0xFFF5F3FF),
    accentColor: Color(0xFFC4B5FD),
    ornament: true,
  ),
  ShareCardTemplate(
    id: 'rose',
    title: 'وردي',
    colors: [Color(0xFF4C0519), Color(0xFF9F1239), Color(0xFFBE185D)],
    textColor: Color(0xFFFFF1F2),
    accentColor: Color(0xFFFDA4AF),
  ),
  ShareCardTemplate(
    id: 'crimson',
    title: 'قرمزي',
    colors: [Color(0xFF450A0A), Color(0xFF991B1B)],
    textColor: Color(0xFFFEF2F2),
    accentColor: Color(0xFFFCA5A5),
    ornament: true,
  ),
  ShareCardTemplate(
    id: 'forest',
    title: 'غابة',
    colors: [Color(0xFF052E16), Color(0xFF166534)],
    textColor: Color(0xFFF0FDF4),
    accentColor: Color(0xFF86EFAC),
    frame: ShareCardFrame.mihrab,
  ),
  ShareCardTemplate(
    id: 'mint',
    title: 'نعناعي',
    colors: [Color(0xFF042F2E), Color(0xFF0D9488)],
    textColor: Color(0xFFECFDF5),
    accentColor: Color(0xFF6EE7B7),
  ),
  ShareCardTemplate(
    id: 'midnight',
    title: 'منتصف الليل',
    colors: [Color(0xFF0B1220), Color(0xFF1E293B), Color(0xFF334155)],
    textColor: Color(0xFFE2E8F0),
    accentColor: Color(0xFF93C5FD),
  ),
  ShareCardTemplate(
    id: 'sand',
    title: 'رملي',
    colors: [Color(0xFFF7EBD3), Color(0xFFE3C79E)],
    textColor: Color(0xFF4A3B24),
    accentColor: Color(0xFFB08968),
    isDark: false,
    frame: ShareCardFrame.corners,
  ),
  ShareCardTemplate(
    id: 'lavender',
    title: 'لافندر',
    colors: [Color(0xFFF3E8FF), Color(0xFFE9D5FF)],
    textColor: Color(0xFF3B0764),
    accentColor: Color(0xFF8B5CF6),
    isDark: false,
  ),
  ShareCardTemplate(
    id: 'marble',
    title: 'رخامي',
    colors: [Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
    textColor: Color(0xFF1E293B),
    accentColor: Color(0xFF64748B),
    isDark: false,
    frame: ShareCardFrame.double,
  ),
  ShareCardTemplate(
    id: 'sepia',
    title: 'سيبيا',
    colors: [Color(0xFFF6EFE3), Color(0xFFE5D5B8)],
    textColor: Color(0xFF3D3426),
    accentColor: Color(0xFF9A7B4F),
    isDark: false,
    frame: ShareCardFrame.thin,
  ),
  ShareCardTemplate(
    id: 'turquoise',
    title: 'فيروزي',
    colors: [Color(0xFF042F3B), Color(0xFF0E7490), Color(0xFF22D3EE)],
    textColor: Color(0xFFECFEFF),
    accentColor: Color(0xFFA5F3FC),
    ornament: true,
  ),
];

ShareCardTemplate shareCardTemplateById(String id) => shareCardTemplates
    .firstWhere((t) => t.id == id, orElse: () => shareCardTemplates.first);

/// Theme values resolved for rendering, including the live app scheme.
class ResolvedCardTheme {
  const ResolvedCardTheme({
    required this.colors,
    required this.textColor,
    required this.accentColor,
    required this.isDark,
    required this.frame,
    required this.ornament,
  });

  final List<Color> colors;
  final Color textColor;
  final Color accentColor;
  final bool isDark;
  final ShareCardFrame frame;
  final bool ornament;
}

/// Resolves [template] against the active [scheme]. The `app` template follows
/// the current application colours (including Material You).
ResolvedCardTheme resolveCardTheme(
  ShareCardTemplate template,
  ColorScheme scheme,
) {
  if (template.id == 'app') {
    return ResolvedCardTheme(
      colors: [scheme.primary, scheme.primaryContainer, scheme.tertiary],
      textColor: scheme.onPrimaryContainer,
      accentColor: scheme.primary,
      isDark: scheme.brightness == Brightness.dark,
      frame: template.frame,
      ornament: template.ornament,
    );
  }
  return ResolvedCardTheme(
    colors: template.colors,
    textColor: template.textColor,
    accentColor: template.accentColor,
    isDark: template.isDark,
    frame: template.frame,
    ornament: template.ornament,
  );
}

/// Which optional elements are drawn on a card.
class ShareCardLayers {
  const ShareCardLayers({
    this.surahName = true,
    this.ayahNumber = true,
    this.frame = false,
    this.ornament = false,
    this.watermark = true,
    this.subtitle = true,
  });

  final bool surahName;
  final bool ayahNumber;
  final bool frame;
  final bool ornament;
  final bool watermark;
  final bool subtitle;

  ShareCardLayers copyWith({
    bool? surahName,
    bool? ayahNumber,
    bool? frame,
    bool? ornament,
    bool? watermark,
    bool? subtitle,
  }) => ShareCardLayers(
    surahName: surahName ?? this.surahName,
    ayahNumber: ayahNumber ?? this.ayahNumber,
    frame: frame ?? this.frame,
    ornament: ornament ?? this.ornament,
    watermark: watermark ?? this.watermark,
    subtitle: subtitle ?? this.subtitle,
  );

  Map<String, Object?> toJson() => {
    'surahName': surahName,
    'ayahNumber': ayahNumber,
    'frame': frame,
    'ornament': ornament,
    'watermark': watermark,
    'subtitle': subtitle,
  };

  static ShareCardLayers fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ShareCardLayers();
    // Terser than a named-parameter helper for a tiny local reader.
    // ignore: avoid_positional_boolean_parameters
    bool read(String key, bool fallback) =>
        json[key] is bool ? json[key]! as bool : fallback;
    return ShareCardLayers(
      surahName: read('surahName', true),
      ayahNumber: read('ayahNumber', true),
      frame: read('frame', false),
      ornament: read('ornament', false),
      watermark: read('watermark', true),
      subtitle: read('subtitle', true),
    );
  }
}

/// A font installed at runtime from a user-selected file.
class UserFont {
  const UserFont({
    required this.family,
    required this.label,
    required this.path,
  });

  /// Family name registered through `FontLoader` (e.g. `user_ab12cd`).
  final String family;

  /// Human readable name (original file name without extension).
  final String label;

  /// Local copy inside the app support directory.
  final String path;

  Map<String, Object?> toJson() => {
    'family': family,
    'label': label,
    'path': path,
  };

  static UserFont? fromJson(Map<String, dynamic> json) {
    final family = json['family'];
    final label = json['label'];
    final path = json['path'];
    if (family is! String || label is! String || path is! String) return null;
    return UserFont(family: family, label: label, path: path);
  }
}

/// Persisted defaults for the export flow.
class ExportPreferences {
  const ExportPreferences({
    this.templateId = 'quranic',
    this.size = ShareCardSize.square,
    this.resolution = ShareCardResolution.standard,
    this.formatIndex = 0,
    this.layers = const ShareCardLayers(),
    this.fontId = 'quran',
    this.backgroundPath,
    this.subtitle = '',
  });

  final String templateId;
  final ShareCardSize size;
  final ShareCardResolution resolution;
  final int formatIndex;
  final ShareCardLayers layers;

  /// `quran`, `app`, or a user font family.
  final String fontId;
  final String? backgroundPath;
  final String subtitle;

  ExportPreferences copyWith({
    String? templateId,
    ShareCardSize? size,
    ShareCardResolution? resolution,
    int? formatIndex,
    ShareCardLayers? layers,
    String? fontId,
    String? backgroundPath,
    String? subtitle,
  }) => ExportPreferences(
    templateId: templateId ?? this.templateId,
    size: size ?? this.size,
    resolution: resolution ?? this.resolution,
    formatIndex: formatIndex ?? this.formatIndex,
    layers: layers ?? this.layers,
    fontId: fontId ?? this.fontId,
    backgroundPath: backgroundPath ?? this.backgroundPath,
    subtitle: subtitle ?? this.subtitle,
  );

  Map<String, Object?> toJson() => {
    'templateId': templateId,
    'size': size.name,
    'resolution': resolution.name,
    'formatIndex': formatIndex,
    'layers': layers.toJson(),
    'fontId': fontId,
    'backgroundPath': backgroundPath,
    'subtitle': subtitle,
  };

  static ExportPreferences fromJson(Map<String, dynamic> json) {
    ShareCardSize size = ShareCardSize.square;
    final sizeName = json['size'];
    if (sizeName is String) {
      for (final candidate in ShareCardSize.values) {
        if (candidate.name == sizeName) size = candidate;
      }
    }
    ShareCardResolution resolution = ShareCardResolution.standard;
    final resolutionName = json['resolution'];
    if (resolutionName is String) {
      for (final candidate in ShareCardResolution.values) {
        if (candidate.name == resolutionName) resolution = candidate;
      }
    }
    return ExportPreferences(
      templateId: json['templateId'] is String
          ? json['templateId']! as String
          : 'quranic',
      size: size,
      resolution: resolution,
      formatIndex: json['formatIndex'] is int ? json['formatIndex']! as int : 0,
      layers: ShareCardLayers.fromJson(
        json['layers'] is Map
            ? Map<String, dynamic>.from(json['layers']! as Map)
            : null,
      ),
      fontId: json['fontId'] is String ? json['fontId']! as String : 'quran',
      backgroundPath: json['backgroundPath'] is String
          ? json['backgroundPath']! as String
          : null,
      subtitle: json['subtitle'] is String ? json['subtitle']! as String : '',
    );
  }
}
