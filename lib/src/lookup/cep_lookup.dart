import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Endereço resolvido a partir de um CEP.
@immutable
class CepAddress {
  const CepAddress({
    required this.cep,
    this.logradouro,
    this.bairro,
    this.cidade,
    this.uf,
  });

  final String cep;
  final String? logradouro;
  final String? bairro;
  final String? cidade;
  final String? uf;
}

/// Busca de CEP plugável — o totem injeta implementação com fallback
/// manual quando offline; o preview usa ViaCEP direto.
abstract interface class CepLookup {
  /// Resolve o endereço do CEP (8 dígitos). Null = não encontrado.
  /// Pode lançar exceção em falha de rede (o renderer trata como
  /// "preenchimento manual").
  Future<CepAddress?> lookup(String cep);
}

/// Implementação via ViaCEP (https://viacep.com.br) — requer rede.
class ViaCepLookup implements CepLookup {
  ViaCepLookup({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<CepAddress?> lookup(String cep) async {
    final digits = cep.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 8) return null;

    final response = await _client.get(
      Uri.parse('https://viacep.com.br/ws/$digits/json/'),
    );

    if (response.statusCode != 200) {
      throw Exception('ViaCEP indisponível (${response.statusCode}).');
    }

    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

    if (decoded['erro'] == true || decoded['erro'] == 'true') return null;

    return CepAddress(
      cep: digits,
      logradouro: decoded['logradouro'] as String?,
      bairro: decoded['bairro'] as String?,
      cidade: decoded['localidade'] as String?,
      uf: decoded['uf'] as String?,
    );
  }
}
