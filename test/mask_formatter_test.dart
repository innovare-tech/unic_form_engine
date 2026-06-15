import 'package:flutter_test/flutter_test.dart';
import 'package:unic_form_engine/unic_form_engine.dart';

void main() {
  group('formatBrazilPhone', () {
    test('vazio e DDD parcial', () {
      expect(formatBrazilPhone(''), '');
      expect(formatBrazilPhone('1'), '(1');
      expect(formatBrazilPhone('11'), '(11) ');
      expect(formatBrazilPhone('1199'), '(11) 99');
    });

    test('fixo (10 dígitos) → (DD) XXXX-XXXX', () {
      expect(formatBrazilPhone('1133334444'), '(11) 3333-4444');
    });

    test('celular (11 dígitos) → (DD) XXXXX-XXXX (9º dígito)', () {
      expect(formatBrazilPhone('11999998888'), '(11) 99999-8888');
    });

    test('alterna o traço automaticamente ao surgir o 9º dígito', () {
      // 10 dígitos: traço após o 4º do assinante.
      expect(formatBrazilPhone('4833334444'), '(48) 3333-4444');
      // + 1 dígito (11 total): vira celular, traço após o 5º.
      expect(formatBrazilPhone('48933334444'), '(48) 93333-4444');
    });

    test('ignora não-dígitos e limita a 11 dígitos (idempotente)', () {
      expect(formatBrazilPhone('(11) 99999-8888'), '(11) 99999-8888');
      expect(formatBrazilPhone('11999998888000'), '(11) 99999-8888');
    });
  });

  group('BrazilPhoneInputFormatter', () {
    TextEditingValue v(String t) => TextEditingValue(text: t);

    test('aplica a máscara durante a digitação', () {
      const formatter = BrazilPhoneInputFormatter();
      final out = formatter.formatEditUpdate(v(''), v('11999998888'));
      expect(out.text, '(11) 99999-8888');
      expect(out.selection.baseOffset, out.text.length);
    });
  });
}
