import 'package:flutter/foundation.dart';

/// Contrato canônico do formulário dinâmico de campanhas UNIC.
///
/// Espelho fiel de `ms-innv-unic-core/src/campaigns/domain/form-definition.ts`.
/// Qualquer mudança aqui exige sincronização com o backend.

enum FormFieldType {
  text('TEXT'),
  number('NUMBER'),
  phone('PHONE'),
  date('DATE'),
  dateRange('DATE_RANGE'),
  document('DOCUMENT'),
  select('SELECT'),
  boolean('BOOLEAN'),
  chips('CHIPS'),
  uf('UF'),
  city('CITY'),
  cepAddress('CEP_ADDRESS');

  const FormFieldType(this.wire);

  /// Valor serializado no contrato JSON.
  final String wire;

  static FormFieldType fromWire(String value) =>
      FormFieldType.values.firstWhere(
        (t) => t.wire == value,
        orElse: () => throw FormatException('Tipo de campo desconhecido: $value'),
      );
}

enum FormDocumentType {
  rg('RG'),
  cpf('CPF'),
  cnpj('CNPJ'),
  cnh('CNH'),
  placa('PLACA');

  const FormDocumentType(this.wire);
  final String wire;

  static FormDocumentType fromWire(String value) =>
      FormDocumentType.values.firstWhere(
        (t) => t.wire == value,
        orElse: () =>
            throw FormatException('Tipo de documento desconhecido: $value'),
      );
}

enum VisibleWhenOperator {
  equals('EQUALS'),
  notEquals('NOT_EQUALS'),
  contains('CONTAINS'),
  isFilled('IS_FILLED');

  const VisibleWhenOperator(this.wire);
  final String wire;

  static VisibleWhenOperator fromWire(String value) =>
      VisibleWhenOperator.values.firstWhere(
        (o) => o.wire == value,
        orElse: () => throw FormatException('Operador desconhecido: $value'),
      );
}

@immutable
class VisibleWhenCondition {
  const VisibleWhenCondition({
    required this.fieldKey,
    required this.operator,
    this.value,
  });

  final String fieldKey;
  final VisibleWhenOperator operator;
  final Object? value;

  factory VisibleWhenCondition.fromJson(Map<String, dynamic> json) =>
      VisibleWhenCondition(
        fieldKey: json['fieldKey'] as String,
        operator: VisibleWhenOperator.fromWire(json['operator'] as String),
        value: json['value'],
      );

  Map<String, dynamic> toJson() => {
        'fieldKey': fieldKey,
        'operator': operator.wire,
        if (value != null) 'value': value,
      };

  @override
  bool operator ==(Object other) =>
      other is VisibleWhenCondition &&
      other.fieldKey == fieldKey &&
      other.operator == operator &&
      other.value == value;

  @override
  int get hashCode => Object.hash(fieldKey, operator, value);
}

@immutable
class FieldRules {
  const FieldRules({
    this.minLength,
    this.maxLength,
    this.regex,
    this.min,
    this.max,
    this.minDate,
    this.maxDate,
    this.documentType,
    this.options,
    this.allowFilter,
    this.multiple,
    this.ufFieldKey,
  });

  // TEXT
  final int? minLength;
  final int? maxLength;
  final String? regex;

  // NUMBER
  final num? min;
  final num? max;

  // DATE / DATE_RANGE (ISO 8601)
  final String? minDate;
  final String? maxDate;

  // DOCUMENT
  final FormDocumentType? documentType;

  // SELECT / CHIPS
  final List<String>? options;
  final bool? allowFilter;
  final bool? multiple;

  // CITY
  final String? ufFieldKey;

  factory FieldRules.fromJson(Map<String, dynamic> json) => FieldRules(
        minLength: (json['minLength'] as num?)?.toInt(),
        maxLength: (json['maxLength'] as num?)?.toInt(),
        regex: json['regex'] as String?,
        min: json['min'] as num?,
        max: json['max'] as num?,
        minDate: json['minDate'] as String?,
        maxDate: json['maxDate'] as String?,
        documentType: json['documentType'] != null
            ? FormDocumentType.fromWire(json['documentType'] as String)
            : null,
        options: (json['options'] as List?)?.map((e) => e as String).toList(),
        allowFilter: json['allowFilter'] as bool?,
        multiple: json['multiple'] as bool?,
        ufFieldKey: json['ufFieldKey'] as String?,
      );

  Map<String, dynamic> toJson() => {
        if (minLength != null) 'minLength': minLength,
        if (maxLength != null) 'maxLength': maxLength,
        if (regex != null) 'regex': regex,
        if (min != null) 'min': min,
        if (max != null) 'max': max,
        if (minDate != null) 'minDate': minDate,
        if (maxDate != null) 'maxDate': maxDate,
        if (documentType != null) 'documentType': documentType!.wire,
        if (options != null) 'options': options,
        if (allowFilter != null) 'allowFilter': allowFilter,
        if (multiple != null) 'multiple': multiple,
        if (ufFieldKey != null) 'ufFieldKey': ufFieldKey,
      };
}

@immutable
class FormFieldDefinition {
  const FormFieldDefinition({
    required this.fieldKey,
    required this.label,
    required this.type,
    required this.required,
    this.isWhatsapp = false,
    this.rules = const FieldRules(),
    this.visibleWhen,
  });

  final String fieldKey;
  final String label;
  final FormFieldType type;
  final bool required;
  final bool isWhatsapp;
  final FieldRules rules;
  final VisibleWhenCondition? visibleWhen;

  factory FormFieldDefinition.fromJson(Map<String, dynamic> json) =>
      FormFieldDefinition(
        fieldKey: json['fieldKey'] as String,
        label: json['label'] as String,
        type: FormFieldType.fromWire(json['type'] as String),
        required: json['required'] as bool? ?? false,
        isWhatsapp: json['isWhatsapp'] as bool? ?? false,
        rules: json['rules'] != null
            ? FieldRules.fromJson(json['rules'] as Map<String, dynamic>)
            : const FieldRules(),
        visibleWhen: json['visibleWhen'] != null
            ? VisibleWhenCondition.fromJson(
                json['visibleWhen'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'fieldKey': fieldKey,
        'label': label,
        'type': type.wire,
        'required': required,
        if (isWhatsapp) 'isWhatsapp': isWhatsapp,
        'rules': rules.toJson(),
        if (visibleWhen != null) 'visibleWhen': visibleWhen!.toJson(),
      };
}

@immutable
class FormPageDefinition {
  const FormPageDefinition({this.title, required this.fields});

  final String? title;
  final List<FormFieldDefinition> fields;

  factory FormPageDefinition.fromJson(Map<String, dynamic> json) =>
      FormPageDefinition(
        title: json['title'] as String?,
        fields: (json['fields'] as List? ?? [])
            .map((f) => FormFieldDefinition.fromJson(f as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        if (title != null) 'title': title,
        'fields': fields.map((f) => f.toJson()).toList(),
      };
}

@immutable
class FormDefinition {
  const FormDefinition({required this.pages});

  final List<FormPageDefinition> pages;

  factory FormDefinition.fromJson(Map<String, dynamic> json) => FormDefinition(
        pages: (json['pages'] as List? ?? [])
            .map((p) => FormPageDefinition.fromJson(p as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'pages': pages.map((p) => p.toJson()).toList(),
      };

  /// Achata todos os campos de todas as páginas, na ordem.
  List<FormFieldDefinition> get allFields =>
      pages.expand((p) => p.fields).toList();

  FormFieldDefinition? fieldByKey(String fieldKey) {
    for (final field in allFields) {
      if (field.fieldKey == fieldKey) return field;
    }
    return null;
  }
}
