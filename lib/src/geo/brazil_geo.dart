import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../validation/form_field_validator.dart' show brazilUfs;

export '../validation/form_field_validator.dart' show brazilUfs;

/// Fonte de cidades por UF — plugável para suportar offline (asset
/// embarcado) e online (IBGE) conforme o app consumidor.
abstract interface class CityProvider {
  Future<List<String>> citiesOf(String uf);
}

/// Cidades a partir do dataset IBGE embarcado no pacote
/// (`assets/brazil_cities.json`) — funciona 100% offline (totem).
class AssetCityProvider implements CityProvider {
  AssetCityProvider({AssetBundle? bundle}) : _bundle = bundle;

  final AssetBundle? _bundle;
  Map<String, List<String>>? _cache;

  @override
  Future<List<String>> citiesOf(String uf) async {
    _cache ??= await _load();
    return _cache![uf.toUpperCase()] ?? const [];
  }

  Future<Map<String, List<String>>> _load() async {
    final bundle = _bundle ?? rootBundle;

    // Consumido como dependência: path prefixado por package.
    // Rodando dentro do próprio pacote (testes/example): path direto.
    String raw;
    try {
      raw = await bundle.loadString(
        'packages/unic_form_engine/assets/brazil_cities.json',
      );
    } catch (_) {
      raw = await bundle.loadString('assets/brazil_cities.json');
    }

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (uf, cities) =>
          MapEntry(uf, (cities as List).map((c) => c as String).toList()),
    );
  }
}

/// Cidades via API pública do IBGE (requer rede) — útil no preview web.
class IbgeCityProvider implements CityProvider {
  IbgeCityProvider({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, List<String>> _cache = {};

  @override
  Future<List<String>> citiesOf(String uf) async {
    final normalized = uf.toUpperCase();
    if (!brazilUfs.contains(normalized)) return const [];

    final cached = _cache[normalized];
    if (cached != null) return cached;

    final response = await _client.get(
      Uri.parse(
        'https://servicodados.ibge.gov.br/api/v1/localidades/estados/$normalized/municipios?orderBy=nome',
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('IBGE indisponível (${response.statusCode}).');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    final cities =
        decoded.map((m) => (m as Map<String, dynamic>)['nome'] as String).toList();

    _cache[normalized] = cities;
    return cities;
  }
}
