# unic_form_engine — Flutter (pacote)

Pacote compartilhado — provê: **form-engine**. Motor de formulários dinâmicos da Unic: renderiza/valida um contrato de form (11 tipos de campo: TEXT, NUMBER, PHONE, DOCUMENT/CPF-CNPJ, SELECTION, YES_OR_NO, etc.) com máscaras, `visibleWhen`, tema por campanha (cores/logo/banner). Usado pelo `unic-frontend` (preview do wizard) e pelo `app-innv-unic-totem` (autoatendimento).

## Dev
- Instalar: `flutter pub get`   Testar: `flutter test`   Analisar: `flutter analyze`
- Distribuído por git tag no org `innovare-tech` (atual: v0.2.0). Consumidores fixam `ref: vX.Y.Z`.

## Layout (`lib/src/`)
- `model/` (`form_models.dart` — `FormFieldType`, contrato), `widgets/` (`form_engine_renderer.dart`, `mask_formatter.dart`), `engine/` (`FormEngineController`), `validation/` (`form_field_validator.dart`), `theme/` (`FormEngineTheme`), `geo/`, `lookup/`. Barrel: `lib/unic_form_engine.dart`.

## Convenções / contrato
- O contrato do form é **espelhado em 3 lugares** — ao mudar um tipo/regra, alinhar: este pacote + `ms-innv-unic-core` (validators) + `unic-frontend` (wizard/labels). Valor armazenado = string mascarada (PHONE/DOCUMENT).
- Preview no wizard usa `readOnly` + `goToPage` (navega sem validar).

## Release (contrato)
- Ao evoluir: bump tag (commit+push+tag), atualizar `ref` nos consumidores e **remover qualquer `dependency_overrides` path** antes de mergear.

## Nunca
- Editar `.dart_tool/`, `build/`. Quebrar o contrato sem alinhar os 3 repos.

## Pronto = `flutter analyze` limpo + `flutter test` verde.
