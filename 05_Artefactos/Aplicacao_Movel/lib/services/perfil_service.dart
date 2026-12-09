import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart'as http;
import 'package:ridesync/services/passeios_service.dart';
import 'package:flutter/foundation.dart';
import 'package:ridesync/services/auth_service.dart';

class PerfilService {
  static Future<Map<String, dynamic>> carregarEstatisticas(
    String token,
  ) async {
    try {
      final resposta = await http.get(
        Uri.parse(
          '${PasseiosService.baseUrl}/api/perfil/estatisticas',
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));
      
      debugPrint('Estatísticas: HTTP ${resposta.statusCode}');
      debugPrint('Resposta: ${resposta.body}');


      if(resposta.statusCode == 401) {
        throw Exception('A sessão expirou. Entra novamente.');
      }
      if (resposta.statusCode != 200) {
        throw Exception('Não foi possivel carregar as estatisticas.');
      }

      return jsonDecode(
        utf8.decode(resposta.bodyBytes),
      ) as Map<String, dynamic>;
    } on TimeoutException {
      throw Exception('O servidor demorou a responder. Tenta novamente');
    } on http.ClientException {
      throw Exception('Não foi possivel contactar o servidor.');
    } on FormatException {
      throw Exception('Não foi possivel ler as estatisticas');
    }
  }

  static Future<Perfil> carregar(String token) {
    return _pedirPerfil(token);
  }

  static Future<Perfil> guardar(String token, Perfil perfil) {
    return _pedirPerfil(token, perfil: perfil);
  }

  static Future<Perfil> _pedirPerfil(String token, {Perfil? perfil}) async {
    final url = Uri.parse('${PasseiosService.baseUrl}/api/auth/perfil');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json; charset=UTF-8',
    };

    late final http.Response resposta;

    try {
      final pedido = perfil == null
          ? http.get(url, headers: headers)
          : http.put(
              url,
              headers: headers,
              body: jsonEncode({
                'nome': perfil.nome,
                'telemovel': perfil.telemovel,
                'localidade': perfil.localidade,
              }),
            );

      resposta = await pedido.timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AuthException('O servidor demorou a responder.');
    } on http.ClientException {
      throw const AuthException('Não foi possivel contactar o servidor.');
    }

    final Object? dados;
    try {
      dados = jsonDecode(utf8.decode(resposta.bodyBytes));
    } on FormatException {
      throw const AuthException('Resposta inválida do servidor.');
    }

    if (dados is! Map<String, dynamic>){
      throw const AuthException('Resposta inválida do servidor');
    }

    if (resposta.statusCode != 200) {
      final mensagem = dados['mensagem'];
      throw AuthException(
        mensagem is String ? mensagem : 'Não foi possivel aceder ao perfil.',
      );
    }

    final nome = dados['nome'];
    final email = dados['email'];
    final telemovel = dados['telemovel'];
    final localidade = dados['localidade'];

    if (nome is! String ||
        email is! String ||
        (telemovel != null && telemovel is! String) ||
        (localidade != null && localidade is! String)) {
      throw const AuthException('Dados de perfil inválidos.');
    }

    return Perfil(
      nome: nome,
      email: email,
      telemovel: (telemovel as String?) ?? '',
      localidade: (localidade as String?) ?? '',
    );
  }
}

class Perfil {
  final String nome;
  final String email;
  final String telemovel;
  final String localidade;

  const Perfil({
    required this.nome,
    required this.email,
    required this.telemovel,
    required this.localidade,
  });
}