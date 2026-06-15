import 'package:flutter_test/flutter_test.dart';
import 'package:unic_form_engine/unic_form_engine.dart';

FormFieldDefinition field(
  FormFieldType type, {
  String key = 'campo',
  bool required = true,
  FieldRules rules = const FieldRules(),
  VisibleWhenCondition? visibleWhen,
}) =>
    FormFieldDefinition(
      fieldKey: key,
      label: 'Campo',
      type: type,
      required: required,
      rules: rules,
      visibleWhen: visibleWhen,
    );

void main() {
  group('documentos', () {
    test('CPF: dígito verificador', () {
      expect(isValidCpf('529.982.247-25'), isTrue);
      expect(isValidCpf('52998224725'), isTrue);
      expect(isValidCpf('111.111.111-12'), isFalse);
      expect(isValidCpf('11111111111'), isFalse); // repetido
      expect(isValidCpf('123'), isFalse);
    });

    test('CNPJ: dígito verificador', () {
      expect(isValidCnpj('11.222.333/0001-81'), isTrue);
      expect(isValidCnpj('11222333000181'), isTrue);
      expect(isValidCnpj('11.222.333/0001-82'), isFalse);
      expect(isValidCnpj('00000000000000'), isFalse);
    });

    test('placa: antiga e Mercosul', () {
      expect(isValidPlate('ABC-1234'), isTrue);
      expect(isValidPlate('ABC1234'), isTrue);
      expect(isValidPlate('ABC1D23'), isTrue);
      expect(isValidPlate('abc1d23'), isTrue);
      expect(isValidPlate('INVALIDA'), isFalse);
      expect(isValidPlate('AB-1234'), isFalse);
    });

    test('CNH e RG por tamanho', () {
      expect(isValidCnh('12345678901'), isTrue);
      expect(isValidCnh('123'), isFalse);
      expect(isValidRg('12.345.678-9'), isTrue);
      expect(isValidRg('123'), isFalse);
    });
  });

  group('FormFieldValidator.validate', () {
    test('required vazio → erro; opcional vazio → ok', () {
      expect(
        FormFieldValidator.validate(field(FormFieldType.text), null, {}),
        'Campo obrigatório.',
      );
      expect(
        FormFieldValidator.validate(field(FormFieldType.text), '  ', {}),
        'Campo obrigatório.',
      );
      expect(
        FormFieldValidator.validate(
          field(FormFieldType.text, required: false),
          null,
          {},
        ),
        isNull,
      );
    });

    test('TEXT: min/max/regex', () {
      final rules = const FieldRules(minLength: 3, maxLength: 5);
      expect(
        FormFieldValidator.validate(
            field(FormFieldType.text, rules: rules), 'ab', {}),
        contains('Mínimo'),
      );
      expect(
        FormFieldValidator.validate(
            field(FormFieldType.text, rules: rules), 'abcdef', {}),
        contains('Máximo'),
      );
      expect(
        FormFieldValidator.validate(
          field(
            FormFieldType.text,
            rules: const FieldRules(regex: r'^\d+$'),
          ),
          'abc',
          {},
        ),
        contains('formato'),
      );
    });

    test('NUMBER: range e não-numérico', () {
      final f = field(
        FormFieldType.number,
        rules: const FieldRules(min: 18, max: 120),
      );
      expect(FormFieldValidator.validate(f, 17, {}), contains('mínimo'));
      expect(FormFieldValidator.validate(f, 121, {}), contains('máximo'));
      expect(FormFieldValidator.validate(f, 'abc', {}), contains('numérico'));
      expect(FormFieldValidator.validate(f, '25', {}), isNull);
    });

    test('PHONE: 10 (fixo) ou 11 (celular) dígitos', () {
      final f = field(FormFieldType.phone);
      expect(FormFieldValidator.validate(f, '(11) 99999-8888', {}), isNull);
      expect(FormFieldValidator.validate(f, '(11) 3333-4444', {}), isNull);
      expect(
        FormFieldValidator.validate(f, '(11) 9999', {}),
        'Telefone inválido.',
      );
      expect(
        FormFieldValidator.validate(f, '11999998888777', {}),
        'Telefone inválido.',
      );
    });

    test('DATE: parse e range', () {
      final f = field(
        FormFieldType.date,
        rules: const FieldRules(minDate: '2026-01-01', maxDate: '2026-12-31'),
      );
      expect(FormFieldValidator.validate(f, 'lixo', {}), 'Data inválida.');
      expect(
        FormFieldValidator.validate(f, '2025-06-01', {}),
        contains('mínima'),
      );
      expect(
        FormFieldValidator.validate(f, '2027-06-01', {}),
        contains('máxima'),
      );
      expect(FormFieldValidator.validate(f, '2026-06-15', {}), isNull);
    });

    test('DATE_RANGE: início ≤ fim', () {
      final f = field(FormFieldType.dateRange);
      expect(
        FormFieldValidator.validate(f, {'start': '2026-06-10'}, {}),
        contains('início e fim'),
      );
      expect(
        FormFieldValidator.validate(
          f,
          {'start': '2026-06-20', 'end': '2026-06-10'},
          {},
        ),
        contains('posterior'),
      );
      expect(
        FormFieldValidator.validate(
          f,
          {'start': '2026-06-10', 'end': '2026-06-20'},
          {},
        ),
        isNull,
      );
    });

    test('SELECT/CHIPS: opções e multiplicidade', () {
      final f = field(
        FormFieldType.select,
        rules: const FieldRules(options: ['A', 'B']),
      );
      expect(FormFieldValidator.validate(f, 'C', {}), contains('inválida'));
      expect(
        FormFieldValidator.validate(f, ['A', 'B'], {}),
        contains('uma opção'),
      );
      expect(FormFieldValidator.validate(f, 'A', {}), isNull);

      final multi = field(
        FormFieldType.chips,
        rules: const FieldRules(options: ['A', 'B'], multiple: true),
      );
      expect(FormFieldValidator.validate(multi, ['A', 'B'], {}), isNull);
    });

    test('UF e CITY', () {
      expect(
        FormFieldValidator.validate(field(FormFieldType.uf), 'XX', {}),
        'UF inválida.',
      );
      expect(
        FormFieldValidator.validate(field(FormFieldType.uf), 'sc', {}),
        isNull,
      );
      expect(
        FormFieldValidator.validate(field(FormFieldType.city), 'Chapecó', {}),
        isNull,
      );
    });

    test('CEP_ADDRESS: 8 dígitos', () {
      final f = field(FormFieldType.cepAddress);
      expect(
        FormFieldValidator.validate(f, {'cep': '123'}, {}),
        contains('8 dígitos'),
      );
      expect(
        FormFieldValidator.validate(f, {'cep': '89801-000'}, {}),
        isNull,
      );
    });

    test('campo oculto por visibleWhen nunca é inválido', () {
      final placa = field(
        FormFieldType.document,
        key: 'placa',
        rules: const FieldRules(documentType: FormDocumentType.placa),
        visibleWhen: const VisibleWhenCondition(
          fieldKey: 'tem_veiculo',
          operator: VisibleWhenOperator.equals,
          value: true,
        ),
      );

      // Oculto (tem_veiculo=false): nem required nem formato reclamam.
      expect(
        FormFieldValidator.validate(placa, null, {'tem_veiculo': false}),
        isNull,
      );
      expect(
        FormFieldValidator.validate(placa, 'LIXO', {'tem_veiculo': false}),
        isNull,
      );

      // Visível: valida normalmente.
      expect(
        FormFieldValidator.validate(placa, null, {'tem_veiculo': true}),
        'Campo obrigatório.',
      );
      expect(
        FormFieldValidator.validate(placa, 'ABC1D23', {'tem_veiculo': true}),
        isNull,
      );
    });

    test('operadores visibleWhen: IS_FILLED, NOT_EQUALS, CONTAINS', () {
      FormFieldDefinition withOp(VisibleWhenOperator op, [Object? value]) =>
          field(
            FormFieldType.text,
            key: 'dependente',
            visibleWhen: VisibleWhenCondition(
              fieldKey: 'origem',
              operator: op,
              value: value,
            ),
          );

      expect(
        FormFieldValidator.isVisible(
            withOp(VisibleWhenOperator.isFilled), {'origem': 'x'}),
        isTrue,
      );
      expect(
        FormFieldValidator.isVisible(
            withOp(VisibleWhenOperator.isFilled), {}),
        isFalse,
      );
      expect(
        FormFieldValidator.isVisible(
            withOp(VisibleWhenOperator.notEquals, 'A'), {'origem': 'B'}),
        isTrue,
      );
      expect(
        FormFieldValidator.isVisible(
          withOp(VisibleWhenOperator.contains, 'Seguro'),
          {'origem': ['Seguro', 'Rastreador']},
        ),
        isTrue,
      );
      expect(
        FormFieldValidator.isVisible(
          withOp(VisibleWhenOperator.contains, 'seguro'),
          {'origem': 'Quero Seguro'},
        ),
        isTrue,
      );
    });
  });
}
