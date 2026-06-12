import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unic_form_engine/unic_form_engine.dart';

/// Exemplo canônico da techspec (tasks/prd-unic-campaigns-core/techspec.md).
const canonicalJson = {
  'pages': [
    {
      'title': 'Seus dados',
      'fields': [
        {
          'fieldKey': 'nome',
          'label': 'Nome',
          'type': 'TEXT',
          'required': true,
          'rules': {'minLength': 3, 'maxLength': 120},
        },
        {
          'fieldKey': 'whatsapp',
          'label': 'WhatsApp',
          'type': 'TEXT',
          'required': true,
          'isWhatsapp': true,
          'rules': <String, dynamic>{},
        },
        {
          'fieldKey': 'cpf',
          'label': 'CPF',
          'type': 'DOCUMENT',
          'required': true,
          'rules': {'documentType': 'CPF'},
        },
        {
          'fieldKey': 'uf',
          'label': 'UF',
          'type': 'UF',
          'required': true,
          'rules': <String, dynamic>{},
        },
        {
          'fieldKey': 'cidade',
          'label': 'Cidade',
          'type': 'CITY',
          'required': true,
          'rules': {'ufFieldKey': 'uf'},
        },
      ],
    },
    {
      'title': 'Veículo',
      'fields': [
        {
          'fieldKey': 'tem_veiculo',
          'label': 'Tem veículo?',
          'type': 'BOOLEAN',
          'required': true,
          'rules': <String, dynamic>{},
        },
        {
          'fieldKey': 'placa',
          'label': 'Placa',
          'type': 'DOCUMENT',
          'required': true,
          'rules': {'documentType': 'PLACA'},
          'visibleWhen': {
            'fieldKey': 'tem_veiculo',
            'operator': 'EQUALS',
            'value': true,
          },
        },
      ],
    },
  ],
};

void main() {
  group('FormDefinition (contrato)', () {
    test('round-trip JSON do exemplo canônico sem perda', () {
      final definition = FormDefinition.fromJson(canonicalJson);
      final serialized = definition.toJson();

      expect(jsonEncode(serialized), jsonEncode(canonicalJson));
    });

    test('expõe allFields na ordem e fieldByKey', () {
      final definition = FormDefinition.fromJson(canonicalJson);

      expect(definition.pages, hasLength(2));
      expect(definition.allFields.map((f) => f.fieldKey).toList(), [
        'nome', 'whatsapp', 'cpf', 'uf', 'cidade', 'tem_veiculo', 'placa',
      ]);
      expect(definition.fieldByKey('placa')?.type, FormFieldType.document);
      expect(
        definition.fieldByKey('placa')?.rules.documentType,
        FormDocumentType.placa,
      );
      expect(definition.fieldByKey('inexistente'), isNull);
    });

    test('tipo desconhecido lança FormatException', () {
      expect(
        () => FormFieldDefinition.fromJson({
          'fieldKey': 'x',
          'label': 'X',
          'type': 'WHATEVER',
          'required': false,
        }),
        throwsFormatException,
      );
    });

    test('campo WhatsApp marcado é identificável', () {
      final definition = FormDefinition.fromJson(canonicalJson);
      final whatsapp =
          definition.allFields.where((f) => f.isWhatsapp).toList();
      expect(whatsapp, hasLength(1));
      expect(whatsapp.single.fieldKey, 'whatsapp');
    });
  });
}
