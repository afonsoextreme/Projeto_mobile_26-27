import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart'as http;
import 'package:ridesync/services/passeios_service.dart';
import 'package:flutter/foundation.dart';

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
}