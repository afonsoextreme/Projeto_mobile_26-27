import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum TipoAlerta { avaria, ajuda, paragem, combustivel, emergencia }

extension TipoAlertaInfo on TipoAlerta {
  String get rotulo => switch (this) {
        TipoAlerta.avaria => 'Avaria',
        TipoAlerta.ajuda => 'Preciso de ajuda',
        TipoAlerta.paragem => 'Preciso de parar',
        TipoAlerta.combustivel => 'Combustível',
        TipoAlerta.emergencia => 'Emergência',
      };

  String get descricao => switch (this) {
        TipoAlerta.avaria => 'Furo, falha mecânica ou outro problema no veículo',
        TipoAlerta.ajuda => 'Algo não está bem e preciso que alguém venha ter comigo',
        TipoAlerta.paragem => 'Pede ao grupo para parar ou esperar por ti',
        TipoAlerta.combustivel => 'Preciso de uma bomba de gasolina',
        TipoAlerta.emergencia => 'Acidente ou perigo. Liga também para o 112',
      };

  IconData get icone => switch (this) {
        TipoAlerta.avaria => Icons.build_circle_outlined,
        TipoAlerta.ajuda => Icons.front_hand_outlined,
        TipoAlerta.paragem => Icons.pause_circle_outline,
        TipoAlerta.combustivel => Icons.local_gas_station_outlined,
        TipoAlerta.emergencia => Icons.emergency_outlined,
      };

  Color get cor => switch (this) {
        TipoAlerta.avaria => const Color(0xFFEA580C),
        TipoAlerta.ajuda => const Color(0xFFDC2626),
        TipoAlerta.paragem => const Color(0xFFCA8A04),
        TipoAlerta.combustivel => const Color(0xFF7C3AED),
        TipoAlerta.emergencia => const Color(0xFFB91C1C),
      };
}

TipoAlerta? tipoAlertaDaApi(Object? valor) {
  for (final tipo in TipoAlerta.values) {
    if (tipo.name == valor) return tipo;
  }

  return null;
}

/// Ícone de cada função do staff (tabela `funcao`).
IconData? iconeDaFuncao(String funcao) {
  switch (funcao.trim().toLowerCase()) {
    case 'guia':
      return Icons.flag_rounded;
    case 'vassoura':
      return Icons.cleaning_services;
    case 'batedor':
      return Icons.traffic;
    case 'mecânico':
    case 'mecanico':
      return Icons.build;
    case 'fotógrafo':
    case 'fotografo':
      return Icons.photo_camera;
    case 'socorrista':
      return Icons.medical_services;
    default:
      return null;
  }
}

String formatarDistancia(double metros) {
  if (metros < 1000) {
    return '${metros.round()} m';
  }

  return '${(metros / 1000).toStringAsFixed(1)} km';
}

String formatarHa(int segundos) {
  if (segundos < 10) return 'agora';
  if (segundos < 60) return 'há $segundos s';
  if (segundos < 3600) return 'há ${segundos ~/ 60} min';

  return 'há ${segundos ~/ 3600} h';
}

double? _decimal(Object? valor) => valor is num ? valor.toDouble() : null;

int _inteiro(Object? valor) => valor is num ? valor.toInt() : 0;

class LocalizacaoMembro {
  final LatLng posicao;
  final double? precisao;
  final double? rumo;
  final double? velocidadeKmh;
  final int segundos;

  const LocalizacaoMembro({
    required this.posicao,
    required this.segundos,
    this.precisao,
    this.rumo,
    this.velocidadeKmh,
  });

  /// Sem atualizações há mais de 1 minuto.
  bool get semSinal => segundos > 60;

  static LocalizacaoMembro? deJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;

    final latitude = _decimal(json['latitude']);
    final longitude = _decimal(json['longitude']);

    if (latitude == null || longitude == null) return null;

    return LocalizacaoMembro(
      posicao: LatLng(latitude, longitude),
      precisao: _decimal(json['precisao']),
      rumo: _decimal(json['rumo']),
      velocidadeKmh: _decimal(json['velocidade']),
      segundos: _inteiro(json['segundos']),
    );
  }
}

class MembroGrupo {
  final int id;
  final String nome;
  final String? tipo;
  final List<String> funcoes;
  final String? veiculoTipo;
  final String? veiculoDescricao;
  final LocalizacaoMembro? localizacao;

  const MembroGrupo({
    required this.id,
    required this.nome,
    required this.funcoes,
    this.tipo,
    this.veiculoTipo,
    this.veiculoDescricao,
    this.localizacao,
  });

  bool get ehGuia => funcoes.any((f) => f.trim().toLowerCase() == 'guia');

  bool get ehMota {
    final tipoVeiculo = (veiculoTipo ?? '').toLowerCase();

    return tipoVeiculo == 'mota' ||
        tipoVeiculo == 'scooter' ||
        tipoVeiculo == 'enduro';
  }

  IconData? get iconeFuncao {
    for (final funcao in funcoes) {
      final icone = iconeDaFuncao(funcao);
      if (icone != null) return icone;
    }

    return null;
  }

  String get primeiroNome {
    final partes = nome.trim().split(RegExp(r'\s+'));
    return partes.isEmpty || partes.first.isEmpty ? '?' : partes.first;
  }

  String get iniciais {
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .toList();

    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();

    return (partes.first.substring(0, 1) + partes.last.substring(0, 1))
        .toUpperCase();
  }

  /// "Guia, Mecânico" ou, sem funções, o tipo de participação.
  String? get papel {
    if (funcoes.isNotEmpty) return funcoes.join(', ');

    return tipo;
  }

  factory MembroGrupo.deJson(Map<String, dynamic> json) {
    final veiculo = json['veiculo'];
    String? tipoVeiculo;
    String? descricaoVeiculo;

    if (veiculo is Map<String, dynamic>) {
      tipoVeiculo = veiculo['tipo'] is String ? veiculo['tipo'] as String : null;

      final partes = <String>[
        if (veiculo['marca'] is String && (veiculo['marca'] as String).isNotEmpty)
          veiculo['marca'] as String,
        if (veiculo['modelo'] is String &&
            (veiculo['modelo'] as String).isNotEmpty)
          veiculo['modelo'] as String,
      ];

      descricaoVeiculo = partes.isEmpty ? tipoVeiculo : partes.join(' ');
    }

    final funcoes = json['funcoes'];

    return MembroGrupo(
      id: _inteiro(json['id']),
      nome: json['nome'] is String ? json['nome'] as String : '?',
      tipo: json['tipo'] is String ? json['tipo'] as String : null,
      funcoes: funcoes is List
          ? funcoes.whereType<String>().toList()
          : const <String>[],
      veiculoTipo: tipoVeiculo,
      veiculoDescricao: descricaoVeiculo,
      localizacao: LocalizacaoMembro.deJson(json['localizacao']),
    );
  }
}

class AlertaGrupo {
  final int id;
  final int utilizadorId;
  final String nome;
  final TipoAlerta tipo;
  final String mensagem;
  final LatLng? posicao;
  final int segundos;

  const AlertaGrupo({
    required this.id,
    required this.utilizadorId,
    required this.nome,
    required this.tipo,
    required this.mensagem,
    required this.segundos,
    this.posicao,
  });

  static AlertaGrupo? deJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;

    final tipo = tipoAlertaDaApi(json['tipo']);
    if (tipo == null) return null;

    final latitude = _decimal(json['latitude']);
    final longitude = _decimal(json['longitude']);

    return AlertaGrupo(
      id: _inteiro(json['id']),
      utilizadorId: _inteiro(json['utilizadorId']),
      nome: json['nome'] is String ? json['nome'] as String : '?',
      tipo: tipo,
      mensagem: json['mensagem'] is String ? json['mensagem'] as String : '',
      segundos: _inteiro(json['segundos']),
      posicao: latitude == null || longitude == null
          ? null
          : LatLng(latitude, longitude),
    );
  }
}

class ParagemPasseio {
  final int id;
  final String nome;
  final String tipo;
  final String localidade;
  final String descricao;
  final LatLng posicao;
  final int ordem;
  final int? paragemMin;

  const ParagemPasseio({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.localidade,
    required this.descricao,
    required this.posicao,
    required this.ordem,
    this.paragemMin,
  });

  IconData get icone {
    switch (tipo.trim().toLowerCase()) {
      case 'café':
      case 'cafe':
        return Icons.local_cafe;
      case 'bomba de gasolina':
        return Icons.local_gas_station;
      case 'restaurante':
        return Icons.restaurant;
      case 'miradouro':
        return Icons.landscape;
      case 'praia':
        return Icons.beach_access;
      case 'monumento':
      case 'museu':
        return Icons.account_balance;
      case 'aldeia':
        return Icons.holiday_village;
      default:
        return Icons.place;
    }
  }

  static ParagemPasseio? deJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;

    final latitude = _decimal(json['latitude']);
    final longitude = _decimal(json['longitude']);

    if (latitude == null || longitude == null) return null;

    return ParagemPasseio(
      id: _inteiro(json['id']),
      nome: json['nome'] is String ? json['nome'] as String : 'Paragem',
      tipo: json['tipo'] is String ? json['tipo'] as String : '',
      localidade: json['localidade'] is String ? json['localidade'] as String : '',
      descricao: json['descricao'] is String ? json['descricao'] as String : '',
      posicao: LatLng(latitude, longitude),
      ordem: _inteiro(json['ordem']),
      paragemMin: json['paragemMin'] is num
          ? (json['paragemMin'] as num).toInt()
          : null,
    );
  }
}

class EstadoGrupo {
  final bool ativo;
  final int? euId;
  final String? euTipo;
  final bool euEhStaff;
  final bool euEhOrganizador;
  final List<MembroGrupo> membros;
  final List<AlertaGrupo> alertas;

  const EstadoGrupo({
    required this.ativo,
    required this.euEhStaff,
    required this.euEhOrganizador,
    required this.membros,
    required this.alertas,
    this.euId,
    this.euTipo,
  });

  factory EstadoGrupo.deJson(Map<String, dynamic> json) {
    final eu = json['eu'] is Map<String, dynamic>
        ? json['eu'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final membros = json['membros'];
    final alertas = json['alertas'];

    return EstadoGrupo(
      ativo: json['ativo'] == true,
      euId: eu['id'] is num ? (eu['id'] as num).toInt() : null,
      euTipo: eu['tipo'] is String ? eu['tipo'] as String : null,
      euEhStaff: eu['ehStaff'] == true,
      euEhOrganizador: eu['ehOrganizador'] == true || eu['tipo'] == 'Organizador',
      membros: membros is List
          ? membros
              .whereType<Map<String, dynamic>>()
              .map(MembroGrupo.deJson)
              .toList()
          : const <MembroGrupo>[],
      alertas: alertas is List
          ? alertas
              .map(AlertaGrupo.deJson)
              .whereType<AlertaGrupo>()
              .toList()
          : const <AlertaGrupo>[],
    );
  }
}
