import 'package:flutter/material.dart';

/// Ícone exibido na tela de sucesso (conjunto curado).
///
/// O `wire` é espelhado pelo backend (`ms-innv-unic-core`, enum `SuccessIcon`).
/// Qualquer mudança aqui exige sincronização com o backend.
enum SuccessIcon {
  check('CHECK', Icons.check_circle_rounded),
  celebration('CELEBRATION', Icons.celebration_rounded),
  favorite('FAVORITE', Icons.favorite_rounded),
  star('STAR', Icons.stars_rounded),
  verified('VERIFIED', Icons.verified_rounded),
  trophy('TROPHY', Icons.emoji_events_rounded),
  thumbUp('THUMB_UP', Icons.thumb_up_rounded),
  gift('GIFT', Icons.card_giftcard_rounded);

  const SuccessIcon(this.wire, this.iconData);

  /// Valor serializado no contrato JSON.
  final String wire;

  /// Ícone Material correspondente.
  final IconData iconData;

  /// Faz parse tolerante: valor desconhecido/nulo cai em [SuccessIcon.check].
  static SuccessIcon fromWire(String? value) => SuccessIcon.values.firstWhere(
        (i) => i.wire == value,
        orElse: () => SuccessIcon.check,
      );
}

/// Configuração da tela exibida quando o participante conclui o cadastro.
///
/// Espelho de `ms-innv-unic-core` (`theme.successScreen`). Não inclui a
/// imagem customizada: ela é passada como `ImageProvider` ao renderer
/// (resolvida de uma URL presigned ou de bytes), exatamente como o
/// logo/banner — assim a config permanece serializável e estável.
@immutable
class SuccessScreenConfig {
  const SuccessScreenConfig({
    this.title = defaultTitle,
    this.message = defaultMessage,
    this.icon = SuccessIcon.check,
    this.buttonLabel = defaultButtonLabel,
    this.autoResetSeconds,
    this.confetti = false,
  });

  static const String defaultTitle = 'Tudo certo!';
  static const String defaultMessage = 'Recebemos seu cadastro com sucesso.';
  static const String defaultButtonLabel = 'Fazer novo cadastro';

  /// Título de destaque (ex.: "Tudo certo!").
  final String title;

  /// Mensagem de apoio sob o título.
  final String message;

  /// Ícone exibido quando não há imagem customizada.
  final SuccessIcon icon;

  /// Rótulo do botão que reinicia para um novo cadastro.
  final String buttonLabel;

  /// Segundos até reiniciar automaticamente para um novo cadastro
  /// (autoatendimento/totem). Null = permanece na tela até tocar no botão.
  final int? autoResetSeconds;

  /// Anima confete ao concluir.
  final bool confetti;

  factory SuccessScreenConfig.fromJson(Map<String, dynamic> json) =>
      SuccessScreenConfig(
        title: _orDefault(json['title'], defaultTitle),
        message: _orDefault(json['message'], defaultMessage),
        icon: SuccessIcon.fromWire(json['icon'] as String?),
        buttonLabel: _orDefault(json['buttonLabel'], defaultButtonLabel),
        autoResetSeconds: (json['autoResetSeconds'] as num?)?.toInt(),
        confetti: json['confetti'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'message': message,
        'icon': icon.wire,
        'buttonLabel': buttonLabel,
        if (autoResetSeconds != null) 'autoResetSeconds': autoResetSeconds,
        'confetti': confetti,
      };

  static String _orDefault(Object? value, String fallback) {
    final str = value is String ? value.trim() : '';
    return str.isEmpty ? fallback : str;
  }

  @override
  bool operator ==(Object other) =>
      other is SuccessScreenConfig &&
      other.title == title &&
      other.message == message &&
      other.icon == icon &&
      other.buttonLabel == buttonLabel &&
      other.autoResetSeconds == autoResetSeconds &&
      other.confetti == confetti;

  @override
  int get hashCode => Object.hash(
        title,
        message,
        icon,
        buttonLabel,
        autoResetSeconds,
        confetti,
      );
}
