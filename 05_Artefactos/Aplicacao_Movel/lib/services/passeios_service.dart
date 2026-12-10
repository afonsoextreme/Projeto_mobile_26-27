import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ridesync/models/passeio.dart';
import 'package:ridesync/services/sessao_store.dart';
import 'package:ridesync/models/veiculo.dart';


class PasseiosService {
  static const String baseUrl = 'http://localhost:3000';

  static Future<Map<String, dynamic>> previsualizarPercurso({
    required String partida,
    required String destino,
  }) async {
    final token = SessaoStore.token;

    if (token == null || token.isEmpty) {
      throw Exception('Inicia sessão para escolher um checkpoint.');
    } 
    
    final resposta = await http
        .post(
          Uri.parse('$baseUrl/api/passeios/previsualizar-percurso'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json; charset=UTF-8'
          },
          body: jsonEncode({'partida': partida, 'destino': destino}),
        )
        .timeout(const Duration(seconds: 45));
    debugPrint('Pré-visualização do percurso: HTTP ${resposta.statusCode}');
    
    if (resposta.statusCode == 401) {
      throw Exception('A sessão expirou. Entra novamente.');
    }

    final dados = jsonDecode(utf8.decode(resposta.bodyBytes));

    if (resposta.statusCode != 200 || dados is! Map<String, dynamic>) {
      final mensagem = dados is Map<String, dynamic> ? dados['mensagem'] :null;
      throw Exception(
        mensagem is String ? mensagem : 'Não foi possivel carregar o mapa.'
      );
    }

    return dados;
  }

  static Future<List<Passeio>> listarPasseios() async {
    final token = SessaoStore.token;

    final resposta = await http
        .get(
          Uri.parse('$baseUrl/api/passeios'),
          headers: {
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          }
        )
        .timeout(const Duration(seconds: 10));
    if(resposta.statusCode != 200){
      throw Exception(
        'Erro ao carregar passeios: ${resposta.statusCode}',
      );
    }

    final dados = jsonDecode(
      utf8.decode(resposta.bodyBytes),
    ) as List<dynamic>;

    final passeios = dados.map((item){
      final json = item as Map<String, dynamic>;

      return Passeio(
        id: json['id'] as int,
        souOrganizador: SessaoStore.iniciada.value &&
            json['organizadorId'] == SessaoStore.utilizadorId,
        nome: json['nome'] as String, 
        descricao: json['descricao'] as String, 
        partida: json ['partida'] as String, 
        destino: json['destino'] as String,
        checkpointNome: json['checkpointNome'] as String?, 
        dataHora: DateTime.parse(json['data'] as String).toLocal(), 
        limiteParticipantes: json['limiteParticipantes'] as int,
        participantesBase: (json['participantes'] as num).toInt(),
        inscrito: json['inscrito'] == 1 || json['inscrito'] == true,
        veiculoSelecionado: json['veiculoId'] == null
            ? null
            : Veiculo(
                id: json['veiculoId'] as int,
                tipo: json['veiculoTipo'] as String, 
                marca: json['veiculoMarca'] as String, 
                modelo: json['veiculoModelo'] as String, 
                matricula: json['veiculoMatricula'] as String,
              ),
        estado: switch(json['estado']){
          'emCurso' => EstadoPasseio.emCurso,
          'terminado' => EstadoPasseio.terminado,
          'cancelado' => EstadoPasseio.cancelado,
          _ => EstadoPasseio.agendado,
        },
      );
    }).toList();

    passeios.sort(
      (a, b) => a.dataHora.compareTo(b.dataHora),
    );

    return passeios;
  }

  static Future<List<Map<String, dynamic>>> listarParticipantes(
    int passeioId
  ) async {
    final token = SessaoStore.token;

    if (token == null || token.isEmpty) {
      throw Exception('Inicia sessão para consultar os participantes.');
    }

    final resposta = await http.get(
      Uri.parse('$baseUrl/api/passeios/$passeioId/participantes'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (resposta.statusCode == 403) {
      throw Exception('Só o organizador pode consultar a lista');
    }

    if (resposta.statusCode != 200) {
      throw Exception('Não foi possivel carregar os participantes');
    }

    final dados = jsonDecode(utf8.decode(resposta.bodyBytes)) as List<dynamic>;
    return dados.cast<Map<String, dynamic>>();
  }

  static Future<void> guardarEstadoRapido(int passeioId, String estado) async {
    final token = SessaoStore.token;

    if (token == null || token.isEmpty) {
      throw Exception('Inicia sessão para alterar o teu estado');
    }

    final resposta = await http.put(
      Uri.parse('$baseUrl/api/passeios/$passeioId/estado-rapido'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({'estado': estado}),
    ).timeout(const Duration(seconds: 15));
    

    if (resposta.statusCode == 403) {
      throw Exception('Tens de estar inscrito num passeio em curso');
    }

    if (resposta.statusCode != 200) {
      throw Exception('Não foi possível guardar o estado.');
    }
  }

  static Future<List<Map<String, dynamic>>> listarEstadosRapidos(int id) async {
    final token = SessaoStore.token;

    if (token == null || token.isEmpty) {
      throw Exception('Inicia sessão para consultar os estados do grupo.');
    } 

    final resposta = await http.get(
      Uri.parse('$baseUrl/api/passeios/$id/estados-rapidos'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 8));

    if (resposta.statusCode != 200) {
      throw Exception('Não foi possível consultar os estados do grupo.');
    }

    final dados = jsonDecode(utf8.decode(resposta.bodyBytes)) as List;
    return dados.cast<Map<String, dynamic>>();
  }

  static Future<Passeio> criarPasseio(Passeio passeio) async {
      final token = SessaoStore.token;

      if (token == null || token.isEmpty) {
        throw Exception('Inicia sessão para criar um passeio');
      }

      final resposta = await http
          .post(
            Uri.parse('$baseUrl/api/passeios'),
            headers: {
              'Content-Type' : 'application/json; charset=UTF-8',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'nome': passeio.nome,
              'descricao': passeio.descricao,
              'partida': passeio.partida,
              'destino': passeio.destino,
              'data': passeio.dataHora.toUtc().toIso8601String(),
              'limiteParticipantes': passeio.limiteParticipantes,
              if (passeio.checkpointId != null) 'checkpointId' : passeio.checkpointId,
            }),
          )
          .timeout(const Duration(seconds: 10));
        if (resposta.statusCode == 401) {
          SessaoStore.sair();

          throw Exception('A sessão expirou. Entra novamente.');
        }

      if (resposta.statusCode != 201) {
        throw Exception(
          'Não foi possivel criar o passeio '
          '(codigo ${resposta.statusCode}).',
        );
      }

      final json = jsonDecode(
        utf8.decode(resposta.bodyBytes),
      ) as Map<String, dynamic>;
        
      return passeio.copywith(
        id: json['id'] as int,
        estado: EstadoPasseio.agendado,
        souOrganizador: true,
      );
    }
  
  static Future<Passeio> alterarEstado(
    Passeio passeio,
    EstadoPasseio estado,
  ) async {
    final token = SessaoStore.token;
    final id = passeio.id;

    if(token == null || token.isEmpty) {
      throw Exception('Este passeio não tem um identificador válido.');
    }

    if (estado != EstadoPasseio.emCurso &&
        estado != EstadoPasseio.terminado) {
      throw Exception('Estado inválido.');
    }

    final resposta = await http
        .patch(
          Uri.parse('$baseUrl/api/passeios/$id/estado'),
          headers: {
            'Content-Type': 'application/json; charset=UTF-8',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'estado' : estado.name}),
        )
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode == 401) {
      SessaoStore.sair();
      throw Exception('A sessão expirou. Entra novamente.');
    }

    final dados = jsonDecode(
      utf8.decode(resposta.bodyBytes),
    ) as Map<String, dynamic>;

    if (resposta.statusCode != 200) {
      throw Exception(
        dados['mensagem'] as String? ??
            'Não foi possivel atualizar o passeio.',
      );
    }

    if (dados['id'] != id || dados['estado'] != estado.name) {
      throw Exception('Não foi possivel confirmar a alteração');
    }

    return passeio.copywith(estado: estado);
  }

  static Future<Passeio> alterarInscricao(
    Passeio passeio, {
      required Veiculo? veiculo,
    }) async {
      final token = SessaoStore.token;
      final id = passeio.id;

      if (token == null || token.isEmpty) {
        throw Exception('Inicia sessao para continuar.');
      }
      if (id == null) {
        throw Exception('Este passeio ainda não foi guardado');
      }
      if (veiculo != null && veiculo.id == null) {
        throw Exception('Escolhe um veiculo da tua garagem.');
      }

      final resposta = await http
          .put(
            Uri.parse('$baseUrl/api/passeios/$id/inscricao'),
            headers: {
              'Content-Type': 'application/json; charset=UTF-8',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'veiculoId': veiculo?.id}),
          )
          .timeout(const Duration(seconds: 10));
      if (SessaoStore.token != token) {
        throw Exception('A sessao mudou. Volta a abrir o passeio.');
      }

      if (resposta.statusCode == 401) {
        throw Exception('A sessão expirou. Entra novamente.');
      }

      final Object? dados;
      try {
        dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      } on FormatException {
        throw Exception(
          'Não foi possível confirmar a inscrição (HTTP ${resposta.statusCode}).',
        );
      }

      if (resposta.statusCode != 200) {
        final mensagem = dados is Map<String, dynamic> ? dados['mensagem'] : null;
        throw Exception(
          mensagem is String ? mensagem : 'Não foi possivel alterar a inscrição.',
        );
      }

      if (dados is! Map<String, dynamic> ||
          dados['inscrito'] is! bool ||
          dados['participantes'] is! int) {
        throw Exception('Não foi possivel confirmar a alteração da inscrição.');
      }

      return passeio.copywith(
        inscrito: dados['inscrito'] as bool,
        participantesBase: dados['participantes'] as int ,

        veiculoSelecionado: veiculo,
      );
    }

    static Future<String> gerarConvite(int passeioId) async {
      final dados = await _pedidoConvite('/api/passeios/$passeioId/convite');
      final codigo = dados['codigo'];

      if (codigo is! String || codigo.isEmpty) {
        throw Exception('O servidor não devolveu um codigo de convite.');
      }

      return 'ridesync:convite:$codigo';
    }

    static Future<int> abrirConvite(String qr) async {
      final resultado = RegExp(r'^ridesync:convite:([a-f0-9]{32})$')
          .firstMatch(qr.trim());

      if(resultado == null) {
        throw Exception('Este QR não é um convite do RideSync');
      }

      final dados = await _pedidoConvite(
        '/api/convites/abrir',
        corpo: {'codigo': resultado.group(1)},
      );

      final id = dados['passeioId'];
      if (id is! int) {
        throw Exception('Não foi possivel identificar o passeio');
      }

      return id;
    }

    static Future<Map<String, dynamic>> _pedidoConvite(
      String caminho, {
        Map<String, dynamic>? corpo,
      }) async {
        final token = SessaoStore.token;

        if (token == null || token.isEmpty) {
          throw Exception('Inicia sessão para continuar.');
        }

        final resposta = await http
            .post(
              Uri.parse('$baseUrl$caminho'),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json; charset=UTF-8',
              },
              body: jsonEncode(corpo ?? <String, dynamic>{}),
            )
            .timeout(const Duration(seconds: 10));
        
        if (SessaoStore.token != token) {
          throw Exception('A sessão mudou. Tenta novamente.');
        }

        final Object? dados;
        try {
          dados = jsonDecode(utf8.decode(resposta.bodyBytes));
        } on FormatException {
          throw Exception('Não foi possivel abrir o convite (HTTP ${resposta.statusCode}).');
        }

        if (resposta.statusCode != 200 || dados is! Map<String, dynamic>) {
          final mensagem = dados is Map<String, dynamic> ? dados['mensagem'] : null;
          throw Exception(
            mensagem is String ? mensagem : 'Não foi possivel concluir o pedido.',
          );
        }

        return dados;
      }
    
    static Future<List<Map<String, dynamic>>> listarPontosInteresse() async {
      final token = SessaoStore.token;

      if (token == null || token.isEmpty) {
        throw Exception('Inicia sessão para escolher um checkpoint.');
      }

      final resposta = await http.get(
        Uri.parse('$baseUrl/api/pontos-interesse'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (resposta.statusCode == 401) {
        throw Exception('A sessao expirou. Entra novamente.');
      }

      if (resposta.statusCode != 200) {
        throw Exception('Não foi possível carregar os pontos de interesse.');
      }

      final dados = jsonDecode(utf8.decode(resposta.bodyBytes)) as List<dynamic>;
      return dados.cast<Map<String, dynamic>>();
    }

}