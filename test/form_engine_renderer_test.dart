import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unic_form_engine/unic_form_engine.dart';

class FakeCityProvider implements CityProvider {
  final Map<String, List<String>> data = {
    'SC': ['Chapecó', 'Florianópolis', 'Xanxerê'],
    'SP': ['Campinas', 'São Paulo'],
  };

  @override
  Future<List<String>> citiesOf(String uf) async => data[uf] ?? const [];
}

FormDefinition allTypesDefinition() => const FormDefinition(
      pages: [
        FormPageDefinition(
          title: 'Tudo',
          fields: [
            FormFieldDefinition(
                fieldKey: 'nome',
                label: 'Nome',
                type: FormFieldType.text,
                required: true),
            FormFieldDefinition(
                fieldKey: 'idade',
                label: 'Idade',
                type: FormFieldType.number,
                required: false),
            FormFieldDefinition(
                fieldKey: 'nascimento',
                label: 'Nascimento',
                type: FormFieldType.date,
                required: false),
            FormFieldDefinition(
                fieldKey: 'periodo',
                label: 'Período',
                type: FormFieldType.dateRange,
                required: false),
            FormFieldDefinition(
              fieldKey: 'cpf',
              label: 'CPF',
              type: FormFieldType.document,
              required: false,
              rules: FieldRules(documentType: FormDocumentType.cpf),
            ),
            FormFieldDefinition(
              fieldKey: 'origem',
              label: 'Origem',
              type: FormFieldType.select,
              required: false,
              rules: FieldRules(options: ['Evento', 'Indicação']),
            ),
            FormFieldDefinition(
                fieldKey: 'aceita_contato',
                label: 'Aceita contato?',
                type: FormFieldType.boolean,
                required: true),
            FormFieldDefinition(
              fieldKey: 'interesses',
              label: 'Interesses',
              type: FormFieldType.chips,
              required: false,
              rules: FieldRules(options: ['Seguro', 'Rastreador'], multiple: true),
            ),
            FormFieldDefinition(
                fieldKey: 'uf', label: 'UF', type: FormFieldType.uf, required: false),
            FormFieldDefinition(
              fieldKey: 'cidade',
              label: 'Município',
              type: FormFieldType.city,
              required: false,
              rules: FieldRules(ufFieldKey: 'uf'),
            ),
            FormFieldDefinition(
                fieldKey: 'endereco',
                label: 'Endereço',
                type: FormFieldType.cepAddress,
                required: false),
          ],
        ),
      ],
    );

Widget host(FormEngineController controller, {CityProvider? cityProvider}) =>
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: FormEngineRenderer(
            controller: controller,
            cityProvider: cityProvider,
          ),
        ),
      ),
    );

/// Rola a ListView (lazy) até o finder ter pelo menos um match.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renderiza os 11 tipos de campo', (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    await tester.pumpWidget(host(controller));

    // Labels com asterisco para obrigatórios (ListView é lazy — rola até cada um).
    final expectedLabels = [
      'Nome *',
      'Idade',
      'Nascimento',
      'Período',
      'CPF',
      'Origem',
      'Aceita contato? *',
      'Interesses',
      'UF',
      'Município',
      'Endereço',
    ];

    for (final label in expectedLabels) {
      await scrollTo(tester, find.text(label));
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('erro inline aparece ao submeter e some ao corrigir',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    await tester.pumpWidget(host(controller));

    await tester.tap(find.text('Concluir cadastro'));
    await tester.pumpAndSettle();

    expect(find.text('Campo obrigatório.'), findsWidgets);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome *'), 'João');
    await tester.pumpAndSettle();

    // Erro do nome sumiu (o do booleano pode continuar).
    final nomeField = tester.widget<TextField>(
      find.descendant(
        of: find.widgetWithText(TextFormField, 'Nome *'),
        matching: find.byType(TextField),
      ),
    );
    expect(nomeField.decoration?.errorText, isNull);
  });

  testWidgets('chips selecionam múltiplos e booleano via SegmentedButton',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    await tester.pumpWidget(host(controller));

    // Booleano primeiro (campo acima dos chips — some do viewport depois).
    await scrollTo(tester, find.text('Aceita contato? *'));
    await tester.tap(find.text('Sim').first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(controller.valueOf('aceita_contato'), isTrue);

    await scrollTo(tester, find.text('Seguro'));

    await tester.tap(find.text('Seguro'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rastreador'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(controller.valueOf('interesses'), ['Seguro', 'Rastreador']);
  });

  testWidgets('CITY lista cidades filtradas pela UF selecionada',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    controller.setValue('uf', 'SC');

    await tester.pumpWidget(host(controller, cityProvider: FakeCityProvider()));

    await scrollTo(tester, find.text('Município'));

    // Tap no InkWell do picker (o label flutuante não recebe hit test).
    await tester.tap(
      find.ancestor(
        of: find.text('Município').first,
        matching: find.byType(InkWell),
      ),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(find.text('Chapecó'), findsOneWidget);
    expect(find.text('Xanxerê'), findsOneWidget);
    expect(find.text('Campinas'), findsNothing); // SP não entra

    await tester.tap(find.text('Chapecó'));
    await tester.pumpAndSettle();

    expect(controller.valueOf('cidade'), 'Chapecó');
  });

  testWidgets('navegação multi-página com gate e submit no final',
      (tester) async {
    const definition = FormDefinition(pages: [
      FormPageDefinition(title: 'P1', fields: [
        FormFieldDefinition(
            fieldKey: 'a', label: 'A', type: FormFieldType.text, required: true),
      ]),
      FormPageDefinition(title: 'P2', fields: [
        FormFieldDefinition(
            fieldKey: 'b', label: 'B', type: FormFieldType.text, required: false),
      ]),
    ]);

    final controller = FormEngineController(definition: definition);
    Map<String, Object?>? submitted;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FormEngineRenderer(
          controller: controller,
          onSubmit: (payload) async => submitted = payload,
        ),
      ),
    ));

    // Gate: página 1 inválida não avança.
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('P1'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'A *'), 'valor');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('P2'), findsOneWidget);

    await tester.tap(find.text('Concluir cadastro'));
    await tester.pumpAndSettle();

    expect(submitted, {'a': 'valor'});
  });

  testWidgets(
      'reset() limpa o TEXTO dos campos na tela (regressão — autoatendimento não vaza dados do participante anterior)',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    await tester.pumpWidget(host(controller));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome *'), 'João Silva');
    await tester.pumpAndSettle();
    expect(controller.valueOf('nome'), 'João Silva');

    controller.reset();
    await tester.pumpAndSettle();

    expect(controller.valueOf('nome'), isNull);
    expect(find.text('João Silva'), findsNothing);
  });

  test('AssetCityProvider carrega o dataset IBGE embarcado (regressão)',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final provider = AssetCityProvider();

    final citiesSc = await provider.citiesOf('SC');
    expect(citiesSc, contains('Chapecó'));
    expect(citiesSc, contains('Florianópolis'));

    final citiesXx = await provider.citiesOf('XX');
    expect(citiesXx, isEmpty);
  });

  testWidgets('máscara de CPF formata a digitação', (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    await tester.pumpWidget(host(controller));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'CPF'), '52998224725');
    await tester.pumpAndSettle();

    expect(controller.valueOf('cpf'), '529.982.247-25');
  });
}
