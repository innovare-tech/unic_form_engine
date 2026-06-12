import 'package:flutter/material.dart';

/// Identidade visual da campanha aplicada ao formulário.
@immutable
class FormEngineTheme {
  const FormEngineTheme({
    this.primaryColor = const Color(0xFF0EA5E9),
    this.secondaryColor = const Color(0xFF0F172A),
    this.logo,
    this.backgroundColor,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final ImageProvider? logo;
  final Color? backgroundColor;

  /// Constrói a partir das cores hex do contrato (`theme.primaryColor`).
  factory FormEngineTheme.fromHex({
    String? primaryHex,
    String? secondaryHex,
    ImageProvider? logo,
  }) =>
      FormEngineTheme(
        primaryColor: _parseHex(primaryHex) ?? const Color(0xFF0EA5E9),
        secondaryColor: _parseHex(secondaryHex) ?? const Color(0xFF0F172A),
        logo: logo,
      );

  static Color? _parseHex(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed != null ? Color(parsed) : null;
  }

  /// ThemeData Material derivado da identidade da campanha.
  ThemeData toThemeData(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      ),
    );
  }
}
