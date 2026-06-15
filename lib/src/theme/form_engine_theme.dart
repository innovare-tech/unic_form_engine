import 'package:flutter/material.dart';

/// Identidade visual da campanha aplicada ao formulário.
@immutable
class FormEngineTheme {
  const FormEngineTheme({
    this.primaryColor = const Color(0xFF0EA5E9),
    this.secondaryColor = const Color(0xFF0F172A),
    this.logo,
    this.backgroundColor,
    this.backgroundImage,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final ImageProvider? logo;
  final Color? backgroundColor;

  /// Banner/fundo da campanha pintado atrás do formulário (cobre a área).
  final ImageProvider? backgroundImage;

  /// Constrói a partir das cores hex do contrato (`theme.primaryColor`).
  factory FormEngineTheme.fromHex({
    String? primaryHex,
    String? secondaryHex,
    ImageProvider? logo,
    ImageProvider? backgroundImage,
  }) =>
      FormEngineTheme(
        primaryColor: _parseHex(primaryHex) ?? const Color(0xFF0EA5E9),
        secondaryColor: _parseHex(secondaryHex) ?? const Color(0xFF0F172A),
        logo: logo,
        backgroundImage: backgroundImage,
      );

  static Color? _parseHex(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed != null ? Color(parsed) : null;
  }

  /// ThemeData Material derivado da identidade da campanha.
  ///
  /// As cores escolhidas pelo operador são aplicadas de forma EXATA
  /// (`primary`/`secondary`), não apenas como semente — o que se vê no
  /// preview/totem é exatamente a cor selecionada. As superfícies/neutros
  /// são harmonizados a partir da primária.
  ThemeData toThemeData(Brightness brightness) {
    final base = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
    );
    final scheme = base.copyWith(
      primary: primaryColor,
      onPrimary: _onColorFor(primaryColor),
      secondary: secondaryColor,
      onSecondary: _onColorFor(secondaryColor),
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: backgroundColor ?? scheme.surface,
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      ),
    );
  }

  /// Preto ou branco conforme o melhor contraste sobre [background].
  static Color _onColorFor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
          ? Colors.white
          : Colors.black;
}
