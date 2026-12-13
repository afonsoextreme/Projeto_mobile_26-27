import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:ridesync/models/grupo.dart';
import 'package:ridesync/services/passeios_service.dart';
import 'package:ridesync/services/sessao_store.dart';

class GrupoException implements Exception {
  final String mensagem;

  /// Erros que não vale a pena repetir (sessão expirada, sem acesso, ...).
  final bool fatal;

  const GrupoException(this.mensagem, {this.fatal = false});

  @override
  String toString() => mensagem;
}

class GrupoService {
  static Uri _url(int edicaoId, String caminho) {
    return Uri.parse(
      '${PasseiosService.baseUrl}/api/passeios/$edicaoId/$caminho',
    );
  }

  static Future<Object?> _pedir(
    String metodo,
    Uri uri, {
    Map<String, dynamic>? corpo,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final token = SessaoStore.token;

    if (token == null || token.isEmpty) {
      throw const GrupoException(
        'Inicia sessão para ver o grupo.',
        fatal: true,
      );
    }

    final cabecalhos = <String, String>{
      'Authorization': 'Bearer $token',
      if (corpo != null) 'Content-Type': 'application/json; charset=UTF-8',
    };

    final http.Response resposta;

    try {
      final Future<http.Response> pedido;

      switch (metodo) {
        case 'GET':
          pedido = http.get(uri, headers: cabecalhos);
        case 'PUT':
          pedido = http.put(
            uri,
            headers: cabecalhos,
            body: jsonEncode(corpo ?? <String, dynamic>{}),
          );
        case 'POST':
          pedido = http.post(
            uri,
            headers: cabecalhos,
            body: jsonEncode(corpo ?? <String, dynamic>{}),
          );
        case 'DELETE':
          pedido = http.delete(uri, headers: cabecalhos);
        default:
          throw ArgumentError('Método não suportado: $metodo');
      }

      resposta = await pedido.timeout(timeout);
    } on TimeoutException {
      throw const GrupoException('O servidor demorou a responder.');
    } catch (_) {
      throw const GrupoException('Sem ligação ao servidor.');
    }

    Object? conteudo;

    if (resposta.bodyBytes.isNotEmpty) {
      try {
        conteudo = jsonDecode(utf8.decode(resposta.bodyBytes));
      } on FormatException {
        conteudo = null;
      }
    }

    if (resposta.statusCode == 401) {
      throw const GrupoException(
        'A sessão expirou. Entra novamente.',
        fatal: true,
      );
    }

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final mensagem =
          conteudo is Map<String, dynamic> && conteudo['mensagem'] is String
              ? conteudo['mensagem'] as String
              : 'Não foi possível concluir o pedido (${resposta.statusCode}).';

      throw GrupoException(
        mensagem,
        fatal: resposta.statusCode == 403 ||
            resposta.statusCode == 404 ||
            resposta.statusCode == 409,
      );
    }

    return conteudo;
  }

  static Future<EstadoGrupo> obterGrupo(int edicaoId) async {
    final dados = await _pedir('GET', _url(edicaoId, 'grupo'));

    if (dados is! Map<String, dynamic>) {
      throw const GrupoException('Resposta inválida do servidor.');
    }

    return EstadoGrupo.deJson(dados);
  }

  static Future<void> enviarLocalizacao(
    int edicaoId, {
    required double latitude,
    required double longitude,
    double? precisao,
    double? rumo,
    double? velocidadeKmh,
  }) async {
    await _pedir(
      'PUT',
      _url(edicaoId, 'localizacao'),
      corpo: {
        'latitude': latitude,
        'longitude': longitude,
        if (precisao != null && precisao.isFinite && precisao >= 0)
          'precisao': precisao,
        if (rumo != null && rumo.isFinite && rumo >= 0 && rumo <= 360)
          'rumo': rumo,
        if (velocidadeKmh != null && velocidadeKmh.isFinite && velocidadeKmh >= 0)
          'velocidade': velocidadeKmh,
      },
    );
  }

  static Future<void> pararPartilha(int edicaoId) async {
    await _pedir('DELETE', _url(edicaoId, 'localizacao'));
  }

  static Future<void> criarAlerta(
    int edicaoId,
    TipoAlerta tipo, {
    String? mensagem,
    LatLng? posicao,
  }) async {
    final texto = mensagem?.trim() ?? '';

    await _pedir(
      'POST',
      _url(edicaoId, 'alertas'),
      corpo: {
        'tipo': tipo.name,
        if (texto.isNotEmpty) 'mensagem': texto,
        if (posicao != null) 'latitude': posicao.latitude,
        if (posicao != null) 'longitude': posicao.longitude,
      },
    );
  }

  static Future<void> resolverAlerta(int edicaoId, int alertaId) async {
    await _pedir('POST', _url(edicaoId, 'alertas/$alertaId/resolver'));
  }

  static Future<List<ParagemPasseio>> obterParagens(int edicaoId) async {
    final dados = await _pedir('GET', _url(edicaoId, 'paragens'));

    if (dados is! List) {
      throw const GrupoException('Resposta inválida do servidor.');
    }

    return dados.map(ParagemPasseio.deJson).whereType<ParagemPasseio>().toList();
  }
}
