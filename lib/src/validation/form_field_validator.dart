import '../model/form_models.dart';
import 'document_validators.dart';

/// Lista das 27 UFs brasileiras.
const List<String> brazilUfs = [
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS',
  'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
  'SP', 'SE', 'TO',
];

/// Validação pura dos valores de um formulário contra o contrato.
///
/// Espelha `CampaignLeadValueValidatorService` (ms-innv-unic-core) e roda
/// em Dart VM (sem Flutter) — testável e reutilizável no preview e no totem.
abstract final class FormFieldValidator {
  /// Valida o valor de um campo. Retorna mensagem de erro pt-BR ou null.
  ///
  /// [allValues] é usado para resolver visibilidade condicional: campo
  /// oculto nunca é inválido.
  static String? validate(
    FormFieldDefinition field,
    Object? value,
    Map<String, Object?> allValues,
  ) {
    if (!isVisible(field, allValues)) return null;

    if (isEmpty(value)) {
      return field.required ? 'Campo obrigatório.' : null;
    }

    return _validateValue(field, value!);
  }

  /// Resolve a condição `visibleWhen` do campo contra os valores atuais.
  static bool isVisible(
    FormFieldDefinition field,
    Map<String, Object?> allValues,
  ) {
    final condition = field.visibleWhen;
    if (condition == null) return true;

    final target = allValues[condition.fieldKey];

    switch (condition.operator) {
      case VisibleWhenOperator.isFilled:
        return !isEmpty(target);
      case VisibleWhenOperator.equals:
        return target == condition.value;
      case VisibleWhenOperator.notEquals:
        return target != condition.value;
      case VisibleWhenOperator.contains:
        if (target is List) return target.contains(condition.value);
        if (target is String) {
          return target
              .toLowerCase()
              .contains('${condition.value}'.toLowerCase());
        }
        return false;
    }
  }

  static bool isEmpty(Object? value) {
    if (value == null) return true;
    if (value is String) return value.trim().isEmpty;
    if (value is List) return value.isEmpty;
    return false;
  }

  static String? _validateValue(FormFieldDefinition field, Object value) {
    final rules = field.rules;

    switch (field.type) {
      case FormFieldType.text:
        if (value is! String) return 'Valor deve ser texto.';
        if (rules.minLength != null && value.length < rules.minLength!) {
          return 'Mínimo de ${rules.minLength} caracteres.';
        }
        if (rules.maxLength != null && value.length > rules.maxLength!) {
          return 'Máximo de ${rules.maxLength} caracteres.';
        }
        if (rules.regex != null && rules.regex!.isNotEmpty) {
          try {
            if (!RegExp(rules.regex!).hasMatch(value)) {
              return 'Valor não atende ao formato exigido.';
            }
          } catch (_) {
            // Regex inválida é bloqueada na criação da campanha.
            return null;
          }
        }
        return null;

      case FormFieldType.number:
        final num? parsed = value is num ? value : num.tryParse('$value');
        if (parsed == null) return 'Valor deve ser numérico.';
        if (rules.min != null && parsed < rules.min!) {
          return 'Valor mínimo: ${rules.min}.';
        }
        if (rules.max != null && parsed > rules.max!) {
          return 'Valor máximo: ${rules.max}.';
        }
        return null;

      case FormFieldType.phone:
        final digits = onlyDigits('$value');
        if (digits.length != 10 && digits.length != 11) {
          return 'Telefone inválido.';
        }
        return null;

      case FormFieldType.date:
        return _validateDate('$value', rules.minDate, rules.maxDate);

      case FormFieldType.dateRange:
        if (value is! Map) return 'Intervalo de datas deve ter início e fim.';
        final start = value['start'];
        final end = value['end'];
        if (start == null || end == null) {
          return 'Intervalo de datas deve ter início e fim.';
        }
        final startError = _validateDate('$start', rules.minDate, rules.maxDate);
        if (startError != null) return startError;
        final endError = _validateDate('$end', rules.minDate, rules.maxDate);
        if (endError != null) return endError;
        final startDate = DateTime.parse('$start');
        final endDate = DateTime.parse('$end');
        if (startDate.isAfter(endDate)) {
          return 'Data inicial não pode ser posterior à final.';
        }
        return null;

      case FormFieldType.document:
        return _validateDocument(rules.documentType, '$value');

      case FormFieldType.select:
      case FormFieldType.chips:
        final options = rules.options ?? const [];
        final selected = value is List ? value : [value];
        if (rules.multiple != true && selected.length > 1) {
          return 'Apenas uma opção pode ser selecionada.';
        }
        for (final item in selected) {
          if (!options.contains('$item')) {
            return 'Opção inválida: "$item".';
          }
        }
        return null;

      case FormFieldType.boolean:
        return value is bool ? null : 'Valor deve ser sim ou não.';

      case FormFieldType.uf:
        return brazilUfs.contains('$value'.toUpperCase())
            ? null
            : 'UF inválida.';

      case FormFieldType.city:
        return value is String && value.trim().isNotEmpty
            ? null
            : 'Cidade inválida.';

      case FormFieldType.cepAddress:
        if (value is! Map) return 'Endereço inválido.';
        final cep = onlyDigits('${value['cep'] ?? ''}');
        if (cep.length != 8) return 'CEP deve ter 8 dígitos.';
        return null;
    }
  }

  static String? _validateDate(String raw, String? minDate, String? maxDate) {
    final date = DateTime.tryParse(raw);
    if (date == null) return 'Data inválida.';
    if (minDate != null) {
      final min = DateTime.tryParse(minDate);
      if (min != null && date.isBefore(min)) {
        return 'Data mínima: ${_formatPtBr(min)}.';
      }
    }
    if (maxDate != null) {
      final max = DateTime.tryParse(maxDate);
      if (max != null && date.isAfter(max)) {
        return 'Data máxima: ${_formatPtBr(max)}.';
      }
    }
    return null;
  }

  static String? _validateDocument(FormDocumentType? type, String raw) {
    switch (type) {
      case FormDocumentType.cpf:
        return isValidCpf(raw) ? null : 'CPF inválido.';
      case FormDocumentType.cnpj:
        return isValidCnpj(raw) ? null : 'CNPJ inválido.';
      case FormDocumentType.rg:
        return isValidRg(raw) ? null : 'RG inválido.';
      case FormDocumentType.cnh:
        return isValidCnh(raw) ? null : 'CNH inválida.';
      case FormDocumentType.placa:
        return isValidPlate(raw) ? null : 'Placa inválida.';
      case null:
        return null;
    }
  }

  static String _formatPtBr(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}
