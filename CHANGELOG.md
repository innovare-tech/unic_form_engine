## 0.2.0

Tela de sucesso, fundo de campanha, campo de telefone e preview — base do runtime offline-first do totem (Task 8.4).

* **feat**: tela de sucesso configurável (`SuccessScreenConfig` + `FormSuccessView`): ícone, título, mensagem, confete, botão e `autoResetSeconds` (auto-reinício em kiosk). Exibida após o submit; `previewSuccess` mostra a tela sem submeter nem auto-resetar.
* **feat**: `FormEngineTheme.backgroundImage` (+ `fromHex(backgroundImage:)`) — banner/fundo da campanha pintado atrás do formulário.
* **feat**: campo `phone` (`PHONE`) com validação de telefone BR (10 ou 11 dígitos) e máscara dinâmica aplicada na digitação.
* **feat**: `FormEngineController.goToPage()` — navegação livre entre páginas no preview do construtor (sem gate de validação); o autoatendimento continua passando por `nextPage`.
* **feat**: barrel passa a exportar `SuccessScreenConfig` e `FormSuccessView`.

## 0.1.1

Fixes da review da Task 4.0:

* **fix**: `reset()` agora limpa o texto dos campos na tela (autoatendimento não exibe dados do participante anterior) — `TextEditingController`s sincronizados com o estado.
* **fix**: `AssetCityProvider` resolve o asset tanto consumido como dependência (`packages/...`) quanto dentro do próprio pacote (fallback).

## 0.1.0

Release inicial — Task 4.0 do PRD `prd-unic-campaigns-core`.

* Contrato canônico (`FormDefinition` + 11 tipos de campo, `visibleWhen`, paginação) com round-trip JSON sem perda.
* `FormFieldValidator` puro (CPF/CNPJ com dígito verificador, placa antiga+Mercosul, datas, regex, opções) espelhando o backend.
* `FormEngineController` (visibilidade em cascata, gate de página, `buildPayload`, `reset`).
* `FormEngineRenderer` Material 3 tematizado (`FormEngineTheme`) com máscaras, bottom sheet com busca, UF/Cidade dependentes e CEP com lookup.
* Geo BR: dataset IBGE embarcado (27 UFs / 5.571 municípios) + providers plugáveis (`AssetCityProvider`, `IbgeCityProvider`, `ViaCepLookup`).
