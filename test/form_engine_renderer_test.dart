import 'dart:convert';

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

Widget host(
  FormEngineController controller, {
  CityProvider? cityProvider,
  FormEngineTheme? theme,
  String? title,
  String? description,
}) =>
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: FormEngineRenderer(
            controller: controller,
            cityProvider: cityProvider,
            theme: theme ?? const FormEngineTheme(),
            title: title,
            description: description,
          ),
        ),
      ),
    );

/// Rola a ListView (lazy) até o finder ter pelo menos um match e garante
/// que o alvo esteja VISÍVEL (não apenas no cacheExtent) antes do tap.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pump();
  }
  await tester.pumpAndSettle();
  if (finder.evaluate().isNotEmpty) {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
  }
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

  testWidgets('tela de sucesso aparece após o submit quando configurada',
      (tester) async {
    const definition = FormDefinition(pages: [
      FormPageDefinition(fields: [
        FormFieldDefinition(
            fieldKey: 'a', label: 'A', type: FormFieldType.text, required: true),
      ]),
    ]);
    final controller = FormEngineController(definition: definition);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FormEngineRenderer(
          controller: controller,
          onSubmit: (_) async {},
          successScreen: const SuccessScreenConfig(
            title: 'Tudo certo!',
            message: 'Recebemos seu cadastro.',
            buttonLabel: 'Novo cadastro',
          ),
        ),
      ),
    ));

    await tester.enterText(find.widgetWithText(TextFormField, 'A *'), 'x');
    await tester.tap(find.text('Concluir cadastro'));
    await tester.pumpAndSettle();

    expect(find.text('Tudo certo!'), findsOneWidget);
    expect(find.text('Recebemos seu cadastro.'), findsOneWidget);
    expect(find.text('Novo cadastro'), findsOneWidget);
    // O formulário saiu de cena.
    expect(find.widgetWithText(TextFormField, 'A *'), findsNothing);
  });

  testWidgets('botão da tela de sucesso reinicia para um novo cadastro',
      (tester) async {
    const definition = FormDefinition(pages: [
      FormPageDefinition(fields: [
        FormFieldDefinition(
            fieldKey: 'a', label: 'A', type: FormFieldType.text, required: true),
      ]),
    ]);
    final controller = FormEngineController(definition: definition);
    var restarts = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FormEngineRenderer(
          controller: controller,
          onSubmit: (_) async {},
          onRestart: () => restarts++,
          successScreen: const SuccessScreenConfig(buttonLabel: 'Recomeçar'),
        ),
      ),
    ));

    await tester.enterText(find.widgetWithText(TextFormField, 'A *'), 'x');
    await tester.tap(find.text('Concluir cadastro'));
    await tester.pumpAndSettle();
    expect(find.text('Recomeçar'), findsOneWidget);

    await tester.tap(find.text('Recomeçar'));
    await tester.pumpAndSettle();

    expect(restarts, 1);
    expect(controller.valueOf('a'), isNull); // reset() limpou os valores
    // Formulário de volta para o novo cadastro.
    expect(find.widgetWithText(TextFormField, 'A *'), findsOneWidget);
  });

  testWidgets('previewSuccess mostra a tela de sucesso sem submeter e sem auto-reset',
      (tester) async {
    const definition = FormDefinition(pages: [
      FormPageDefinition(fields: [
        FormFieldDefinition(
            fieldKey: 'a', label: 'A', type: FormFieldType.text, required: true),
      ]),
    ]);
    final controller = FormEngineController(definition: definition);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FormEngineRenderer(
          controller: controller,
          readOnly: true,
          previewSuccess: true,
          successScreen: const SuccessScreenConfig(
            title: 'Prévia sucesso',
            autoResetSeconds: 1,
            confetti: true,
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Prévia sucesso'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'A *'), findsNothing);

    // Em preview o auto-reset NÃO dispara (não navega sozinho) e o confete
    // termina sem deixar timers pendentes.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Prévia sucesso'), findsOneWidget);
  });

  testWidgets('preview (readOnly) folheia páginas sem gate de validação',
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
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FormEngineRenderer(controller: controller, readOnly: true),
      ),
    ));

    // Sem preencher o obrigatório 'A *', "Continuar" avança no preview.
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('P2'), findsOneWidget);
    expect(controller.errorOf('a'), isNull); // não rodou validação

    // E volta livremente.
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('P1'), findsOneWidget);
  });

  testWidgets('campo PHONE aplica a máscara dinâmica BR ao digitar',
      (tester) async {
    const definition = FormDefinition(pages: [
      FormPageDefinition(fields: [
        FormFieldDefinition(
          fieldKey: 'tel',
          label: 'Telefone',
          type: FormFieldType.phone,
          required: true,
        ),
      ]),
    ]);
    final controller = FormEngineController(definition: definition);
    await tester.pumpWidget(host(controller));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Telefone *'),
      '11999998888',
    );
    await tester.pumpAndSettle();

    expect(find.text('(11) 99999-8888'), findsOneWidget);
    expect(controller.valueOf('tel'), '(11) 99999-8888');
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

  testWidgets('logo da campanha aparece no topo quando definido',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());

    // Sem logo: nenhuma Image no formulário.
    await tester.pumpWidget(host(controller));
    expect(find.byType(Image), findsNothing);

    // Com logo: a Image da identidade aparece no topo.
    final logo = MemoryImage(base64Decode(_transparentPngB64));
    await tester.pumpWidget(
      host(controller, theme: FormEngineTheme(logo: logo)),
    );
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
  });

  test('toThemeData aplica as cores EXATAS (primary/secondary)', () {
    const primary = Color(0xFFAB12CD);
    const secondary = Color(0xFF00C2A8);
    final data = const FormEngineTheme(
      primaryColor: primary,
      secondaryColor: secondary,
    ).toThemeData(Brightness.light);

    expect(data.colorScheme.primary, primary);
    expect(data.colorScheme.secondary, secondary);
  });

  testWidgets('título e descrição da campanha aparecem no header',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    await tester.pumpWidget(host(
      controller,
      title: 'Promo CBF 2026',
      description: 'Cadastre-se e concorra a prêmios',
    ));

    expect(find.text('Promo CBF 2026'), findsOneWidget);
    expect(find.text('Cadastre-se e concorra a prêmios'), findsOneWidget);
  });

  testWidgets('fundo (banner) não quebra o render do formulário',
      (tester) async {
    final controller = FormEngineController(definition: allTypesDefinition());
    final banner = MemoryImage(base64Decode(_transparentPngB64));
    await tester.pumpWidget(
      host(controller, theme: FormEngineTheme(backgroundImage: banner)),
    );
    await tester.pump();

    expect(find.text('Concluir cadastro'), findsOneWidget);
  });
}

/// PNG 1x1 transparente (base64) para exercitar o render do logo sem rede.
const String _transparentPngB64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
