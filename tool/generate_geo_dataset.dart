// Gera assets/brazil_cities.json a partir da API pública do IBGE.
// Uso: dart run tool/generate_geo_dataset.dart
//
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final client = HttpClient();
  print('[geo] Baixando municípios do IBGE...');

  final request = await client.getUrl(
    Uri.parse(
      'https://servicodados.ibge.gov.br/api/v1/localidades/municipios?view=nivelado',
    ),
  );
  final response = await request.close();

  if (response.statusCode != 200) {
    print('[geo] ERRO: IBGE respondeu ${response.statusCode}');
    exitCode = 1;
    return;
  }

  final body = await response.transform(utf8.decoder).join();
  final decoded = jsonDecode(body) as List;

  final byUf = <String, List<String>>{};
  for (final row in decoded) {
    final map = row as Map<String, dynamic>;
    final uf = map['UF-sigla'] as String;
    final city = map['municipio-nome'] as String;
    byUf.putIfAbsent(uf, () => []).add(city);
  }

  for (final cities in byUf.values) {
    cities.sort();
  }

  final sorted = Map.fromEntries(
    byUf.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
  );

  final file = File('assets/brazil_cities.json');
  await file.create(recursive: true);
  await file.writeAsString(jsonEncode(sorted));

  final total = sorted.values.fold<int>(0, (sum, c) => sum + c.length);
  print('[geo] OK: ${sorted.length} UFs, $total municípios → ${file.path}');

  client.close();
}
