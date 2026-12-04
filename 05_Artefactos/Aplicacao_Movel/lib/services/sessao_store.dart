import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
class SessaoStore {
  static const _armazenamento = FlutterSecureStorage();
  static const _chaveSessao = 'ridesync_sessao';
  static const _guardarNoDispositivo = !kIsWeb || kDebugMode;

  static final iniciada = ValueNotifier<bool>(false);

  static int? utilizadorId;
  static String nome = '';
  static String email = '';
  static String? token;

  static Future<void> entrar({
    required int idUtilizador,
    required String nomeUtilizador,
    required String emailUtilizador,
    required String tokenSessao,
  }) async {
    if (_guardarNoDispositivo) {
      await _armazenamento.write(
        key: _chaveSessao, 
        value: jsonEncode({
          'id': idUtilizador,
          'nome': nomeUtilizador,
          'email': emailUtilizador,
          'token': tokenSessao,
        }),
      );
    }

    _ativar(idUtilizador, nomeUtilizador, emailUtilizador, tokenSessao);
  }

  static Future<void> restaurar() async {
    if(!_guardarNoDispositivo) return;

    try {
      final guardado = await _armazenamento.read(key: _chaveSessao);
      if (guardado == null) return;

      final dados = jsonDecode(guardado);
      if (dados is! Map<String, dynamic> ||
          dados['id'] is! int ||
          dados['nome'] is! String ||
          dados['email'] is! String ||
          dados['token'] is! String ||
          !_dentroDaValidade(dados['token'] as String)) {
        await sair();
        return;
      }

      _ativar(
        dados['id'] as int,
        dados['nome'] as String,
        dados['email'] as String,
        dados['token'] as String,
      );
    } on FormatException {
      await sair();
    }
  }

  static bool _dentroDaValidade(String token) {
    final partes = token.split('.');
    if (partes.length != 3) return false;

    final conteudo = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(partes[1]))),
    );
    if (conteudo is! Map<String,dynamic>) return false;

    final expira = conteudo['exp'];
    return expira is int &&
        expira > DateTime.now().millisecondsSinceEpoch ~/1000;
  }

  static void _ativar(int id, String novoNome, String novoEmail, String jwt) {
    utilizadorId = id;
    nome = novoNome;
    email = novoEmail;
    token = jwt;
    iniciada.value = true;
  }

  static Future<void> sair() async {
    if(_guardarNoDispositivo) {
      await _armazenamento.delete(key: _chaveSessao);
    }

    utilizadorId = null;
    nome = '';
    email = '';
    token = null;
    iniciada.value = false;
  }
}