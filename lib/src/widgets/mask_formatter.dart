import 'package:flutter/services.dart';

import '../model/form_models.dart';

/// Formatter de máscara simples: `#` = dígito, `A` = letra, `*` = alfanumérico.
class SimpleMaskFormatter extends TextInputFormatter {
  SimpleMaskFormatter(this.mask);

  final String mask;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final buffer = StringBuffer();
    var rawIndex = 0;

    for (var i = 0; i < mask.length && rawIndex < raw.length; i++) {
      final maskChar = mask[i];
      final rawChar = raw[rawIndex];

      switch (maskChar) {
        case '#':
          if (RegExp(r'\d').hasMatch(rawChar)) {
            buffer.write(rawChar);
            rawIndex++;
          } else {
            rawIndex++;
            i--; // tenta o mesmo slot com o próximo caractere
          }
        case 'A':
          if (RegExp(r'[a-zA-Z]').hasMatch(rawChar)) {
            buffer.write(rawChar.toUpperCase());
            rawIndex++;
          } else {
            rawIndex++;
            i--;
          }
        case '*':
          buffer.write(rawChar.toUpperCase());
          rawIndex++;
        default:
          buffer.write(maskChar);
      }
    }

    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Máscara de digitação por tipo de documento.
String? maskForDocument(FormDocumentType? type) {
  switch (type) {
    case FormDocumentType.cpf:
      return '###.###.###-##';
    case FormDocumentType.cnpj:
      return '##.###.###/####-##';
    case FormDocumentType.cnh:
      return '###########';
    case FormDocumentType.placa:
      return 'AAA-#*##';
    case FormDocumentType.rg:
    case null:
      return null;
  }
}

const String cepMask = '#####-###';

/// Formata uma sequência de dígitos como telefone brasileiro com DDD.
///
/// Alterna automaticamente a máscara conforme a quantidade de dígitos:
/// - até 10 dígitos → fixo: `(DD) XXXX-XXXX`
/// - 11 dígitos → celular com 9º dígito: `(DD) XXXXX-XXXX`
///
/// Aceita entrada já mascarada (ignora tudo que não for dígito) e limita
/// a 11 dígitos. Retorna a string formatada conforme o que foi digitado.
String formatBrazilPhone(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  final d = digits.length > 11 ? digits.substring(0, 11) : digits;
  if (d.isEmpty) return '';

  final buffer = StringBuffer('(');
  buffer.write(d.substring(0, d.length < 2 ? d.length : 2));
  if (d.length < 2) return buffer.toString();
  buffer.write(') ');
  if (d.length == 2) return buffer.toString();

  final subscriber = d.substring(2);
  // 9 dígitos no assinante (total 11) → celular 5+4; senão fixo 4+4.
  final breakAt = subscriber.length > 8 ? 5 : 4;
  if (subscriber.length <= breakAt) {
    buffer.write(subscriber);
  } else {
    buffer.write(subscriber.substring(0, breakAt));
    buffer.write('-');
    buffer.write(subscriber.substring(breakAt));
  }
  return buffer.toString();
}

/// Máscara de digitação de telefone BR com DDD e 9º dígito automático.
class BrazilPhoneInputFormatter extends TextInputFormatter {
  const BrazilPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = formatBrazilPhone(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
