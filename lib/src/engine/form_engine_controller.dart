import 'package:flutter/foundation.dart';

import '../model/form_models.dart';
import '../validation/form_field_validator.dart';

/// Estado do preenchimento de um formulário dinâmico.
///
/// Responsável por: valores, visibilidade condicional (visibleWhen),
/// navegação entre páginas com gate de validação e montagem do payload
/// final (campos ocultos NUNCA entram no payload — espelho do backend).
class FormEngineController extends ChangeNotifier {
  FormEngineController({required this.definition});

  final FormDefinition definition;

  final Map<String, Object?> _values = {};
  final Map<String, String> _errors = {};
  int _currentPageIndex = 0;

  // ---------- Leitura ----------

  Map<String, Object?> get values => Map.unmodifiable(_values);

  Map<String, String> get errors => Map.unmodifiable(_errors);

  int get currentPageIndex => _currentPageIndex;

  FormPageDefinition get currentPage => definition.pages[_currentPageIndex];

  int get pageCount => definition.pages.length;

  bool get isFirstPage => _currentPageIndex == 0;

  bool get isLastPage => _currentPageIndex == pageCount - 1;

  Object? valueOf(String fieldKey) => _values[fieldKey];

  String? errorOf(String fieldKey) => _errors[fieldKey];

  /// Campos da página atual que estão visíveis com os valores atuais.
  List<FormFieldDefinition> get visibleFieldsOfCurrentPage =>
      currentPage.fields.where(isFieldVisible).toList();

  bool isFieldVisible(FormFieldDefinition field) =>
      FormFieldValidator.isVisible(field, _values);

  // ---------- Escrita ----------

  /// Define o valor de um campo, recalculando visibilidade condicional.
  /// Campos que ficarem ocultos têm valor e erro descartados.
  void setValue(String fieldKey, Object? value) {
    if (FormFieldValidator.isEmpty(value)) {
      _values.remove(fieldKey);
    } else {
      _values[fieldKey] = value;
    }

    // Revalida no onChanged apenas se o campo já tinha erro (UX padrão).
    if (_errors.containsKey(fieldKey)) {
      final field = definition.fieldByKey(fieldKey);
      if (field != null) {
        final error = FormFieldValidator.validate(field, value, _values);
        if (error == null) {
          _errors.remove(fieldKey);
        } else {
          _errors[fieldKey] = error;
        }
      }
    }

    _pruneHiddenFields();
    notifyListeners();
  }

  /// Remove valores/erros de campos que ficaram ocultos (cascata:
  /// A abre B, B abre C → fechar A limpa B e C).
  void _pruneHiddenFields() {
    var changed = true;
    while (changed) {
      changed = false;
      for (final field in definition.allFields) {
        if (!isFieldVisible(field) && _values.containsKey(field.fieldKey)) {
          _values.remove(field.fieldKey);
          _errors.remove(field.fieldKey);
          changed = true;
        }
      }
    }
  }

  // ---------- Validação ----------

  /// Valida os campos VISÍVEIS da página atual. Retorna true se válida.
  bool validateCurrentPage() {
    var valid = true;

    for (final field in currentPage.fields) {
      if (!isFieldVisible(field)) {
        _errors.remove(field.fieldKey);
        continue;
      }
      final error =
          FormFieldValidator.validate(field, _values[field.fieldKey], _values);
      if (error == null) {
        _errors.remove(field.fieldKey);
      } else {
        _errors[field.fieldKey] = error;
        valid = false;
      }
    }

    notifyListeners();
    return valid;
  }

  /// Valida o formulário inteiro. Retorna mapa fieldKey → erro (vazio = ok).
  Map<String, String> validateAll() {
    _errors.clear();

    for (final field in definition.allFields) {
      if (!isFieldVisible(field)) continue;
      final error =
          FormFieldValidator.validate(field, _values[field.fieldKey], _values);
      if (error != null) {
        _errors[field.fieldKey] = error;
      }
    }

    notifyListeners();
    return Map.unmodifiable(_errors);
  }

  // ---------- Navegação ----------

  /// Avança para a próxima página se a atual estiver válida.
  bool nextPage() {
    if (!validateCurrentPage()) return false;
    if (isLastPage) return false;
    _currentPageIndex++;
    notifyListeners();
    return true;
  }

  void previousPage() {
    if (isFirstPage) return;
    _currentPageIndex--;
    notifyListeners();
  }

  /// Navega diretamente para [index] SEM validar a página atual.
  ///
  /// Usado no preview do construtor, onde o operador precisa folhear as
  /// páginas para conferir o layout sem preencher nada. No autoatendimento
  /// real a navegação para frente continua passando por [nextPage] (gate).
  void goToPage(int index) {
    if (index < 0 || index >= pageCount || index == _currentPageIndex) return;
    _currentPageIndex = index;
    notifyListeners();
  }

  // ---------- Submissão ----------

  /// Payload final: apenas campos visíveis e preenchidos.
  Map<String, Object?> buildPayload() {
    final payload = <String, Object?>{};
    for (final field in definition.allFields) {
      if (!isFieldVisible(field)) continue;
      final value = _values[field.fieldKey];
      if (!FormFieldValidator.isEmpty(value)) {
        payload[field.fieldKey] = value;
      }
    }
    return payload;
  }

  /// Limpa tudo para um novo cadastro (modo autoatendimento).
  void reset() {
    _values.clear();
    _errors.clear();
    _currentPageIndex = 0;
    notifyListeners();
  }
}
