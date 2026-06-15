import 'package:flutter_test/flutter_test.dart';
import 'package:unic_form_engine/unic_form_engine.dart';

/// A abre B (IS_FILLED), B abre C (EQUALS 'sim') — cadeia de condicionais.
FormDefinition chainedDefinition() => const FormDefinition(
      pages: [
        FormPageDefinition(
          title: 'Página 1',
          fields: [
            FormFieldDefinition(
              fieldKey: 'a',
              label: 'A',
              type: FormFieldType.text,
              required: true,
            ),
            FormFieldDefinition(
              fieldKey: 'b',
              label: 'B',
              type: FormFieldType.text,
              required: true,
              visibleWhen: VisibleWhenCondition(
                fieldKey: 'a',
                operator: VisibleWhenOperator.isFilled,
              ),
            ),
            FormFieldDefinition(
              fieldKey: 'c',
              label: 'C',
              type: FormFieldType.text,
              required: false,
              visibleWhen: VisibleWhenCondition(
                fieldKey: 'b',
                operator: VisibleWhenOperator.equals,
                value: 'sim',
              ),
            ),
          ],
        ),
        FormPageDefinition(
          title: 'Página 2',
          fields: [
            FormFieldDefinition(
              fieldKey: 'extra',
              label: 'Extra',
              type: FormFieldType.text,
              required: true,
            ),
          ],
        ),
      ],
    );

void main() {
  group('visibilidade encadeada', () {
    test('A abre B, B abre C; fechar A limpa B e C do estado e do payload',
        () {
      final controller = FormEngineController(definition: chainedDefinition());
      final def = controller.definition;

      // Início: só A visível.
      expect(controller.isFieldVisible(def.fieldByKey('b')!), isFalse);
      expect(controller.isFieldVisible(def.fieldByKey('c')!), isFalse);

      controller.setValue('a', 'preenchido');
      expect(controller.isFieldVisible(def.fieldByKey('b')!), isTrue);

      controller.setValue('b', 'sim');
      expect(controller.isFieldVisible(def.fieldByKey('c')!), isTrue);

      controller.setValue('c', 'algo');
      expect(controller.buildPayload(),
          {'a': 'preenchido', 'b': 'sim', 'c': 'algo'});

      // Fechar A derruba a cadeia inteira (poda em cascata).
      controller.setValue('a', '');
      expect(controller.valueOf('b'), isNull);
      expect(controller.valueOf('c'), isNull);
      expect(controller.buildPayload(), isEmpty);
    });
  });

  group('navegação com gate de validação', () {
    test('nextPage bloqueia com campo obrigatório inválido', () {
      final controller = FormEngineController(definition: chainedDefinition());

      expect(controller.nextPage(), isFalse);
      expect(controller.currentPageIndex, 0);
      expect(controller.errorOf('a'), 'Campo obrigatório.');

      controller.setValue('a', 'ok');
      controller.setValue('b', 'não');

      expect(controller.nextPage(), isTrue);
      expect(controller.currentPageIndex, 1);

      controller.previousPage();
      expect(controller.currentPageIndex, 0);
    });

    test('campo oculto não bloqueia a página', () {
      final controller = FormEngineController(definition: chainedDefinition());

      // 'a' vazio → 'b' (required) está OCULTO e não pode travar.
      controller.setValue('a', 'x');
      controller.setValue('b', 'qualquer');

      expect(controller.validateCurrentPage(), isTrue);
    });

    test('goToPage navega SEM validar e ignora índices fora do intervalo', () {
      final controller = FormEngineController(definition: chainedDefinition());

      // Pula para a página 2 com a 1 inválida (preview do construtor).
      controller.goToPage(1);
      expect(controller.currentPageIndex, 1);
      expect(controller.errorOf('a'), isNull);

      // Índices inválidos são no-op.
      controller.goToPage(99);
      expect(controller.currentPageIndex, 1);
      controller.goToPage(-1);
      expect(controller.currentPageIndex, 1);

      controller.goToPage(0);
      expect(controller.currentPageIndex, 0);
    });
  });

  group('validateAll e payload', () {
    test('validateAll cobre todas as páginas visíveis', () {
      final controller = FormEngineController(definition: chainedDefinition());
      controller.setValue('a', 'ok');
      controller.setValue('b', 'não');

      final errors = controller.validateAll();

      // 'extra' (página 2) obrigatório e vazio.
      expect(errors, {'extra': 'Campo obrigatório.'});
    });

    test('buildPayload exclui ocultos mesmo com lixo residual', () {
      final controller = FormEngineController(definition: chainedDefinition());
      controller.setValue('a', 'ok');
      controller.setValue('b', 'não'); // 'c' segue oculto
      controller.setValue('extra', 'fim');

      expect(controller.buildPayload(), {
        'a': 'ok',
        'b': 'não',
        'extra': 'fim',
      });
    });

    test('reset limpa valores, erros e volta pra primeira página', () {
      final controller = FormEngineController(definition: chainedDefinition());
      controller.setValue('a', 'ok');
      controller.setValue('b', 'não');
      controller.nextPage();

      controller.reset();

      expect(controller.values, isEmpty);
      expect(controller.errors, isEmpty);
      expect(controller.currentPageIndex, 0);
    });

    test('revalida no setValue apenas quando o campo já tinha erro', () {
      final controller = FormEngineController(definition: chainedDefinition());

      controller.setValue('a', 'x');
      expect(controller.errorOf('a'), isNull);

      controller.validateCurrentPage(); // 'b' oculto? não: a preenchido → b required vazio
      expect(controller.errorOf('b'), 'Campo obrigatório.');

      controller.setValue('b', 'preenchido');
      expect(controller.errorOf('b'), isNull);
    });
  });
}
