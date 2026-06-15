import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/form_engine_controller.dart';
import '../geo/brazil_geo.dart';
import '../lookup/cep_lookup.dart';
import '../model/form_models.dart';
import '../model/success_screen.dart';
import '../theme/form_engine_theme.dart';
import 'form_success_view.dart';
import 'mask_formatter.dart';

/// Renderizador do formulário dinâmico de campanhas.
///
/// Mesmo motor usado no mockup do wizard (torre) e no totem — o que o
/// operador vê no preview é exatamente o que roda na ponta.
class FormEngineRenderer extends StatefulWidget {
  const FormEngineRenderer({
    super.key,
    required this.controller,
    this.theme = const FormEngineTheme(),
    this.title,
    this.description,
    this.cityProvider,
    this.cepLookup,
    this.onSubmit,
    this.submitLabel = 'Concluir cadastro',
    this.readOnly = false,
    this.successScreen,
    this.successImage,
    this.onRestart,
    this.previewSuccess = false,
  });

  final FormEngineController controller;
  final FormEngineTheme theme;

  /// Título da campanha exibido no topo do formulário (acima dos campos).
  final String? title;

  /// Descrição/subtítulo da campanha exibida sob o título.
  final String? description;

  /// Fonte de cidades para campos CITY (asset offline ou IBGE online).
  final CityProvider? cityProvider;

  /// Busca de CEP. Null = preenchimento manual do endereço.
  final CepLookup? cepLookup;

  /// Chamado quando a última página é validada com sucesso.
  final Future<void> Function(Map<String, Object?> payload)? onSubmit;

  final String submitLabel;

  /// Modo edição do wizard (campos não interativos).
  final bool readOnly;

  /// Configuração da tela de sucesso. Null = o renderer não mostra tela de
  /// sucesso (o consumidor trata o submit). Quando presente, ao concluir o
  /// cadastro o renderer exibe a tela configurada.
  final SuccessScreenConfig? successScreen;

  /// Imagem customizada da tela de sucesso (resolvida pelo consumidor a
  /// partir de uma URL presigned ou bytes), sobrepõe o ícone.
  final ImageProvider? successImage;

  /// Chamado ao reiniciar para um novo cadastro (botão ou auto-reset).
  final VoidCallback? onRestart;

  /// Exibe a tela de sucesso imediatamente (preview do construtor), sem
  /// precisar preencher/submeter o formulário.
  final bool previewSuccess;

  @override
  State<FormEngineRenderer> createState() => _FormEngineRendererState();
}

class _FormEngineRendererState extends State<FormEngineRenderer> {
  bool _submitting = false;
  bool _submitted = false;

  FormEngineController get controller => widget.controller;

  /// Reinicia o motor para um novo cadastro (botão/auto-reset da tela de
  /// sucesso). Mantém o mesmo controller (totem) — o consumidor que precisar
  /// trocar de instância faz isso no [FormEngineRenderer.onRestart].
  void _restart() {
    controller.reset();
    if (mounted) setState(() => _submitted = false);
    widget.onRestart?.call();
  }

  Future<void> _handleAdvance() async {
    if (!controller.isLastPage) {
      // No preview (readOnly) a navegação é LIVRE: o operador folheia as
      // páginas sem preencher nada. No autoatendimento real passa pelo gate.
      if (widget.readOnly) {
        controller.goToPage(controller.currentPageIndex + 1);
      } else {
        controller.nextPage();
      }
      return;
    }

    // Última página: o preview não submete.
    if (widget.readOnly) return;

    if (controller.validateAll().isNotEmpty) return;

    final onSubmit = widget.onSubmit;
    if (onSubmit == null) return;

    setState(() => _submitting = true);
    try {
      await onSubmit(controller.buildPayload());
      if (mounted && widget.successScreen != null) {
        setState(() => _submitted = true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final theme = widget.theme;

    return Theme(
      data: theme.toThemeData(brightness),
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          final hasBackground = theme.backgroundImage != null;

          final content = AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final page = controller.currentPage;
              final visibleFields = controller.visibleFieldsOfCurrentPage;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (theme.logo != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 16),
                      child: Center(
                        child: Image(
                          image: theme.logo!,
                          height: 56,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  _buildHeader(context),
                  if (controller.pageCount > 1)
                    _PageProgress(
                      controller: controller,
                      allowJump: widget.readOnly,
                    ),
                  if (page.title != null && page.title!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                      child: Text(
                        page.title!,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: ListView.separated(
                        key: ValueKey(controller.currentPageIndex),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: visibleFields.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) => _FieldWidget(
                          key: ValueKey(visibleFields[index].fieldKey),
                          field: visibleFields[index],
                          controller: controller,
                          cityProvider: widget.cityProvider,
                          cepLookup: widget.cepLookup,
                          readOnly: widget.readOnly,
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        if (!controller.isFirstPage)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _submitting
                                  ? null
                                  : controller.previousPage,
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 18),
                              ),
                              child: const Text('Voltar'),
                            ),
                          ),
                        if (!controller.isFirstPage)
                          const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: _submitting ? null : _handleAdvance,
                            style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 18),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Text(
                                    controller.isLastPage
                                        ? widget.submitLabel
                                        : 'Continuar',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );

          // Tela de sucesso: após o submit (autoatendimento/totem) ou em
          // preview direto no construtor (previewSuccess), troca o formulário
          // pela tela configurada — usando o MESMO tema/fundo da campanha.
          final showSuccess = widget.successScreen != null &&
              (_submitted || widget.previewSuccess);
          final Widget body = showSuccess
              ? FormSuccessView(
                  config: widget.successScreen!,
                  image: widget.successImage,
                  logo: theme.logo,
                  honorAutoReset: !widget.previewSuccess,
                  onRestart: _restart,
                )
              : content;

          return Container(
            decoration: BoxDecoration(
              color: theme.backgroundColor ?? scheme.surface,
              image: hasBackground
                  ? DecorationImage(
                      image: theme.backgroundImage!,
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            padding: EdgeInsets.all(hasBackground ? 16 : 20),
            child: hasBackground
                ? Container(
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: body,
                  )
                : body,
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final title = widget.title?.trim() ?? '';
    final description = widget.description?.trim() ?? '';
    if (title.isEmpty && description.isEmpty) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          if (title.isNotEmpty)
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PageProgress extends StatelessWidget {
  const _PageProgress({required this.controller, this.allowJump = false});

  final FormEngineController controller;

  /// No preview do construtor, permite tocar num indicador para pular
  /// direto para aquela página (sem gate de validação).
  final bool allowJump;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: List.generate(controller.pageCount, (index) {
        final active = index <= controller.currentPageIndex;
        final bar = AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: active ? scheme.primary : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
        );
        if (!allowJump) return Expanded(child: bar);
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.goToPage(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: bar,
            ),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Campo individual
// ---------------------------------------------------------------------------

class _FieldWidget extends StatefulWidget {
  const _FieldWidget({
    super.key,
    required this.field,
    required this.controller,
    this.cityProvider,
    this.cepLookup,
    required this.readOnly,
  });

  final FormFieldDefinition field;
  final FormEngineController controller;
  final CityProvider? cityProvider;
  final CepLookup? cepLookup;
  final bool readOnly;

  @override
  State<_FieldWidget> createState() => _FieldWidgetState();
}

class _FieldWidgetState extends State<_FieldWidget> {
  late final TextEditingController _textController;

  FormFieldDefinition get field => widget.field;
  FormEngineController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: controller.valueOf(field.fieldKey)?.toString() ?? '',
    );
    controller.addListener(_syncFromController);
  }

  /// Mantém o texto em sincronia com o estado quando o valor é limpo
  /// EXTERNAMENTE (ex.: reset() no autoatendimento) — sem isso, o campo
  /// exibiria dados do participante anterior.
  void _syncFromController() {
    final value = controller.valueOf(field.fieldKey);
    if (value == null && _textController.text.isNotEmpty) {
      _textController.clear();
    }
  }

  @override
  void dispose() {
    controller.removeListener(_syncFromController);
    _textController.dispose();
    super.dispose();
  }

  InputDecoration _decoration({String? hint, Widget? suffix}) => InputDecoration(
        labelText: field.required ? '${field.label} *' : field.label,
        hintText: hint,
        errorText: controller.errorOf(field.fieldKey),
        suffixIcon: suffix,
      );

  @override
  Widget build(BuildContext context) {
    switch (field.type) {
      case FormFieldType.text:
        return _buildText();
      case FormFieldType.number:
        return _buildNumber();
      case FormFieldType.phone:
        return _buildPhone();
      case FormFieldType.date:
        return _buildDate();
      case FormFieldType.dateRange:
        return _buildDateRange();
      case FormFieldType.document:
        return _buildDocument();
      case FormFieldType.select:
        return _buildSelect();
      case FormFieldType.boolean:
        return _buildBoolean();
      case FormFieldType.chips:
        return _buildChips();
      case FormFieldType.uf:
        return _buildUf();
      case FormFieldType.city:
        return _buildCity();
      case FormFieldType.cepAddress:
        return _CepAddressField(
          field: field,
          controller: controller,
          cepLookup: widget.cepLookup,
          readOnly: widget.readOnly,
        );
    }
  }

  Widget _buildText() => TextFormField(
        controller: _textController,
        enabled: !widget.readOnly,
        maxLength: field.rules.maxLength,
        decoration: _decoration(),
        onChanged: (value) => controller.setValue(field.fieldKey, value),
      );

  Widget _buildNumber() => TextFormField(
        controller: _textController,
        enabled: !widget.readOnly,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[\d.,-]')),
        ],
        decoration: _decoration(),
        onChanged: (value) {
          final parsed = num.tryParse(value.replaceAll(',', '.'));
          controller.setValue(field.fieldKey, parsed ?? value);
        },
      );

  Widget _buildPhone() => TextFormField(
        controller: _textController,
        enabled: !widget.readOnly,
        keyboardType: TextInputType.phone,
        inputFormatters: const [BrazilPhoneInputFormatter()],
        decoration: _decoration(hint: '(00) 00000-0000'),
        onChanged: (value) => controller.setValue(field.fieldKey, value),
      );

  Widget _buildDocument() {
    final mask = maskForDocument(field.rules.documentType);
    return TextFormField(
      controller: _textController,
      enabled: !widget.readOnly,
      keyboardType: field.rules.documentType == FormDocumentType.placa
          ? TextInputType.text
          : TextInputType.number,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [if (mask != null) SimpleMaskFormatter(mask)],
      decoration: _decoration(hint: mask?.replaceAll(RegExp(r'[#A*]'), '•')),
      onChanged: (value) => controller.setValue(field.fieldKey, value),
    );
  }

  Widget _buildDate() {
    final raw = controller.valueOf(field.fieldKey) as String?;
    final selected = raw != null ? DateTime.tryParse(raw) : null;

    return _PickerField(
      decoration: _decoration(
        suffix: const Icon(Icons.calendar_today_outlined),
      ),
      text: selected != null ? _formatDate(selected) : '',
      enabled: !widget.readOnly,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selected ?? DateTime.now(),
          firstDate: _parseOr(field.rules.minDate, DateTime(1900)),
          lastDate: _parseOr(field.rules.maxDate, DateTime(2100)),
        );
        if (picked != null) {
          controller.setValue(
            field.fieldKey,
            picked.toIso8601String().substring(0, 10),
          );
        }
      },
    );
  }

  Widget _buildDateRange() {
    final raw = controller.valueOf(field.fieldKey);
    DateTimeRange? selected;
    if (raw is Map) {
      final start = DateTime.tryParse('${raw['start']}');
      final end = DateTime.tryParse('${raw['end']}');
      if (start != null && end != null) {
        selected = DateTimeRange(start: start, end: end);
      }
    }

    return _PickerField(
      decoration: _decoration(suffix: const Icon(Icons.date_range_outlined)),
      text: selected != null
          ? '${_formatDate(selected.start)} a ${_formatDate(selected.end)}'
          : '',
      enabled: !widget.readOnly,
      onTap: () async {
        final picked = await showDateRangePicker(
          context: context,
          initialDateRange: selected,
          firstDate: _parseOr(field.rules.minDate, DateTime(1900)),
          lastDate: _parseOr(field.rules.maxDate, DateTime(2100)),
        );
        if (picked != null) {
          controller.setValue(field.fieldKey, {
            'start': picked.start.toIso8601String().substring(0, 10),
            'end': picked.end.toIso8601String().substring(0, 10),
          });
        }
      },
    );
  }

  Widget _buildSelect() {
    final options = field.rules.options ?? const <String>[];
    final multiple = field.rules.multiple == true;
    final value = controller.valueOf(field.fieldKey);

    final display = multiple
        ? (value is List ? value.join(', ') : '')
        : (value?.toString() ?? '');

    return _PickerField(
      decoration: _decoration(suffix: const Icon(Icons.arrow_drop_down)),
      text: display,
      enabled: !widget.readOnly,
      onTap: () => _showOptionsSheet(
        title: field.label,
        options: options,
        multiple: multiple,
        allowFilter: field.rules.allowFilter == true,
        selected: value is List
            ? value.map((e) => '$e').toList()
            : [if (value != null) '$value'],
        onConfirm: (selection) {
          if (multiple) {
            controller.setValue(
              field.fieldKey,
              selection.isEmpty ? null : selection,
            );
          } else {
            controller.setValue(
              field.fieldKey,
              selection.isEmpty ? null : selection.first,
            );
          }
        },
      ),
    );
  }

  Widget _buildBoolean() {
    final value = controller.valueOf(field.fieldKey);
    final scheme = Theme.of(context).colorScheme;
    final error = controller.errorOf(field.fieldKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: error != null ? scheme.error : scheme.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  field.required ? '${field.label} *' : field.label,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Sim')),
                  ButtonSegment(value: false, label: Text('Não')),
                ],
                selected: value is bool ? {value} : <bool>{},
                emptySelectionAllowed: true,
                onSelectionChanged: widget.readOnly
                    ? null
                    : (selection) => controller.setValue(
                          field.fieldKey,
                          selection.isEmpty ? null : selection.first,
                        ),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 6),
            child: Text(
              error,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }

  Widget _buildChips() {
    final options = field.rules.options ?? const <String>[];
    final multiple = field.rules.multiple != false;
    final value = controller.valueOf(field.fieldKey);
    final selected = value is List
        ? value.map((e) => '$e').toSet()
        : {if (value != null) '$value'};
    final error = controller.errorOf(field.fieldKey);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          field.required ? '${field.label} *' : field.label,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selected.contains(option);
            return FilterChip(
              label: Text(option),
              selected: isSelected,
              onSelected: widget.readOnly
                  ? null
                  : (chosen) {
                      final next = multiple ? {...selected} : <String>{};
                      if (chosen) {
                        next.add(option);
                      } else {
                        next.remove(option);
                      }
                      controller.setValue(
                        field.fieldKey,
                        next.isEmpty ? null : next.toList(),
                      );
                    },
            );
          }).toList(),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }

  Widget _buildUf() {
    final value = controller.valueOf(field.fieldKey)?.toString();

    return DropdownButtonFormField<String>(
      initialValue: brazilUfs.contains(value) ? value : null,
      decoration: _decoration(),
      items: brazilUfs
          .map((uf) => DropdownMenuItem(value: uf, child: Text(uf)))
          .toList(),
      onChanged: widget.readOnly
          ? null
          : (uf) => controller.setValue(field.fieldKey, uf),
    );
  }

  Widget _buildCity() {
    final ufKey = field.rules.ufFieldKey;
    final uf = ufKey != null ? controller.valueOf(ufKey)?.toString() : null;
    final value = controller.valueOf(field.fieldKey)?.toString() ?? '';

    return _PickerField(
      decoration: _decoration(
        hint: uf == null ? 'Selecione a UF primeiro' : null,
        suffix: const Icon(Icons.location_city_outlined),
      ),
      text: value,
      enabled: !widget.readOnly && uf != null,
      onTap: () async {
        final provider = widget.cityProvider;
        List<String> cities = const [];
        if (provider != null && uf != null) {
          try {
            cities = await provider.citiesOf(uf);
          } catch (_) {
            cities = const [];
          }
        }
        if (!mounted) return;

        if (cities.isEmpty) {
          // Sem fonte de cidades: entrada manual.
          final manual = await _promptManualText(
            context,
            title: field.label,
            initial: value,
          );
          if (manual != null && manual.trim().isNotEmpty) {
            controller.setValue(field.fieldKey, manual.trim());
          }
          return;
        }

        await _showOptionsSheet(
          title: field.label,
          options: cities,
          multiple: false,
          allowFilter: true,
          selected: [if (value.isNotEmpty) value],
          onConfirm: (selection) {
            controller.setValue(
              field.fieldKey,
              selection.isEmpty ? null : selection.first,
            );
          },
        );
      },
    );
  }

  Future<void> _showOptionsSheet({
    required String title,
    required List<String> options,
    required bool multiple,
    required bool allowFilter,
    required List<String> selected,
    required void Function(List<String> selection) onConfirm,
  }) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _OptionsSheet(
        title: title,
        options: options,
        multiple: multiple,
        allowFilter: allowFilter,
        initialSelection: selected,
      ),
    );
    if (result != null) onConfirm(result);
  }

  DateTime _parseOr(String? raw, DateTime fallback) =>
      raw != null ? (DateTime.tryParse(raw) ?? fallback) : fallback;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

Future<String?> _promptManualText(
  BuildContext context, {
  required String title,
  String initial = '',
}) {
  final textController = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(controller: textController, autofocus: true),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(textController.text),
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Campo somente-leitura que abre um picker
// ---------------------------------------------------------------------------

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.decoration,
    required this.text,
    required this.onTap,
    required this.enabled,
  });

  final InputDecoration decoration;
  final String text;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: decoration,
        isEmpty: text.isEmpty,
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom sheet de opções (SELECT/CITY) com filtro e multi-seleção
// ---------------------------------------------------------------------------

class _OptionsSheet extends StatefulWidget {
  const _OptionsSheet({
    required this.title,
    required this.options,
    required this.multiple,
    required this.allowFilter,
    required this.initialSelection,
  });

  final String title;
  final List<String> options;
  final bool multiple;
  final bool allowFilter;
  final List<String> initialSelection;

  @override
  State<_OptionsSheet> createState() => _OptionsSheetState();
}

class _OptionsSheetState extends State<_OptionsSheet> {
  late final Set<String> _selection = {...widget.initialSelection};
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _filter.isEmpty
        ? widget.options
        : widget.options
            .where((o) => o.toLowerCase().contains(_filter.toLowerCase()))
            .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  widget.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (widget.allowFilter)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    autofocus: false,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Buscar...',
                    ),
                    onChanged: (value) => setState(() => _filter = value),
                  ),
                ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final option = filtered[index];
                    final isSelected = _selection.contains(option);
                    return ListTile(
                      title: Text(option),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () {
                        if (widget.multiple) {
                          setState(() {
                            if (isSelected) {
                              _selection.remove(option);
                            } else {
                              _selection.add(option);
                            }
                          });
                        } else {
                          Navigator.of(context).pop([option]);
                        }
                      },
                    );
                  },
                ),
              ),
              if (widget.multiple)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () =>
                          Navigator.of(context).pop(_selection.toList()),
                      child: const Text('Confirmar'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CEP + endereço composto
// ---------------------------------------------------------------------------

class _CepAddressField extends StatefulWidget {
  const _CepAddressField({
    required this.field,
    required this.controller,
    this.cepLookup,
    required this.readOnly,
  });

  final FormFieldDefinition field;
  final FormEngineController controller;
  final CepLookup? cepLookup;
  final bool readOnly;

  @override
  State<_CepAddressField> createState() => _CepAddressFieldState();
}

class _CepAddressFieldState extends State<_CepAddressField> {
  late final Map<String, TextEditingController> _parts;
  bool _looking = false;

  Map<String, Object?> get _current {
    final value = widget.controller.valueOf(widget.field.fieldKey);
    return value is Map ? Map<String, Object?>.from(value) : {};
  }

  @override
  void initState() {
    super.initState();
    final current = _current;
    _parts = {
      for (final part in [
        'cep',
        'logradouro',
        'numero',
        'complemento',
        'bairro',
        'cidade',
        'uf',
      ])
        part: TextEditingController(text: '${current[part] ?? ''}'),
    };
    widget.controller.addListener(_syncFromController);
  }

  /// Espelha o reset externo (autoatendimento) — endereço do participante
  /// anterior nunca permanece na tela.
  void _syncFromController() {
    final value = widget.controller.valueOf(widget.field.fieldKey);
    if (value == null &&
        _parts.values.any((c) => c.text.isNotEmpty)) {
      for (final part in _parts.values) {
        part.clear();
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    for (final controller in _parts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _commit() {
    final value = {
      for (final entry in _parts.entries)
        if (entry.value.text.trim().isNotEmpty)
          entry.key: entry.value.text.trim(),
    };
    widget.controller
        .setValue(widget.field.fieldKey, value.isEmpty ? null : value);
  }

  Future<void> _lookupCep() async {
    final lookup = widget.cepLookup;
    if (lookup == null) return;

    setState(() => _looking = true);
    try {
      final address = await lookup.lookup(_parts['cep']!.text);
      if (address != null && mounted) {
        _parts['logradouro']!.text = address.logradouro ?? '';
        _parts['bairro']!.text = address.bairro ?? '';
        _parts['cidade']!.text = address.cidade ?? '';
        _parts['uf']!.text = address.uf ?? '';
        _commit();
      }
    } catch (_) {
      // Offline/erro: preenchimento manual segue disponível.
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final error = widget.controller.errorOf(field.fieldKey);
    final scheme = Theme.of(context).colorScheme;

    Widget part(
      String key,
      String label, {
      int flex = 1,
      TextInputType? keyboard,
      List<TextInputFormatter>? formatters,
      VoidCallback? onEditingComplete,
    }) {
      return Expanded(
        flex: flex,
        child: TextFormField(
          controller: _parts[key],
          enabled: !widget.readOnly,
          keyboardType: keyboard,
          inputFormatters: formatters,
          decoration: InputDecoration(labelText: label),
          onChanged: (_) => _commit(),
          onEditingComplete: onEditingComplete,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          field.required ? '${field.label} *' : field.label,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            part(
              'cep',
              'CEP',
              keyboard: TextInputType.number,
              formatters: [SimpleMaskFormatter(cepMask)],
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 56,
              child: FilledButton.tonal(
                onPressed:
                    widget.readOnly || _looking || widget.cepLookup == null
                        ? null
                        : _lookupCep,
                child: _looking
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Buscar'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(children: [part('logradouro', 'Logradouro', flex: 3)]),
        const SizedBox(height: 12),
        Row(
          children: [
            part('numero', 'Número', keyboard: TextInputType.number),
            const SizedBox(width: 12),
            part('complemento', 'Complemento', flex: 2),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            part('bairro', 'Bairro', flex: 2),
            const SizedBox(width: 12),
            part('cidade', 'Cidade', flex: 2),
            const SizedBox(width: 12),
            part('uf', 'UF'),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }
}
