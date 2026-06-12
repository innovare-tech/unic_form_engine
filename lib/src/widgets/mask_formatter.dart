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
