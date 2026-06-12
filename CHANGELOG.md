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
