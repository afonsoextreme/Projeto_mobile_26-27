import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:ridesync/models/grupo.dart';
import 'package:ridesync/services/grupo_service.dart';

/// Mantém o estado do grupo de uma edição em curso:
///  - vai buscar as posições do grupo de poucos em poucos segundos;
///  - envia a minha posição (com limite de frequência e "batimento"
///    para quem está parado continuar visível);
///  - gere os alertas (avaria, ajuda, ...).
class GrupoController extends ChangeNotifier {
  GrupoController({required this.edicaoId});

  final int edicaoId;

  static const _intervaloAtualizacao = Duration(seconds: 4);
  static const _intervaloEnvio = Duration(seconds: 5);
  static const _intervaloBatimento = Duration(seconds: 20);
  static const _precisaoMaximaMetros = 150.0;

  /// A partir desta distância ao guia (ou ao centro do grupo) alguém
  /// é assinalado como "afastado do grupo".
  static const distanciaMaximaGrupoMetros = 2500.0;

  Timer? _temporizador;
  bool _iniciado = false;
  bool _emPausa = false;
  bool _parado = false;
  bool _libertado = false;
  bool _aAtualizar = false;
  bool _aEnviar = false;
  bool _primeiraCarga = true;
  int _falhasSeguidas = 0;
  final Set<int> _alertasVistos = <int>{};

  Position? _ultimaPosicao;
  DateTime? _ultimoEnvio;
  bool _enviouAlgumaVez = false;

  List<MembroGrupo> _membros = const [];
  List<AlertaGrupo> _alertas = const [];
  List<ParagemPasseio> _paragens = const [];

  int? _meuId;
  String? _meuTipo;
  bool _ehStaff = false;
  bool _ehOrganizador = false;
  bool _partilhar = false;
  bool _partilhaDefinida = false;
  bool _ativo = true;
  String? _erro;

  /// Chamado quando aparece um alerta novo de outra pessoa.
  void Function(AlertaGrupo alerta)? aoNovoAlerta;

  // ------------------------------------------------------------------
  // Estado exposto à interface
  // ------------------------------------------------------------------

  List<MembroGrupo> get membros => _membros;
  List<AlertaGrupo> get alertas => _alertas;
  List<ParagemPasseio> get paragens => _paragens;
  int? get meuId => _meuId;
  String? get meuTipo => _meuTipo;
  bool get ehStaff => _ehStaff;
  bool get ehOrganizador => _ehOrganizador;
  bool get partilhar => _partilhar;
  bool get ativo => _ativo;
  String? get erro => _erro;

  /// Quantas pessoas têm uma localização recente.
  int get totalAPartilhar => _membros
      .where((m) => m.localizacao != null && !m.localizacao!.semSinal)
      .length;

  bool podeResolver(AlertaGrupo alerta) {
    return alerta.utilizadorId == _meuId || _ehOrganizador || _ehStaff;
  }

  LatLng? get _pontoReferencia {
    final frescos = _membros
        .where((m) => m.localizacao != null && !m.localizacao!.semSinal)
        .toList();

    if (frescos.isEmpty) return null;

    for (final membro in frescos) {
      if (membro.ehGuia) return membro.localizacao!.posicao;
    }

    // Sem guia: usa o centro do grupo, desde que haja gente suficiente.
    if (frescos.length < 3) return null;

    var latitude = 0.0;
    var longitude = 0.0;

    for (final membro in frescos) {
      latitude += membro.localizacao!.posicao.latitude;
      longitude += membro.localizacao!.posicao.longitude;
    }

    return LatLng(latitude / frescos.length, longitude / frescos.length);
  }

  /// Distância (em metros) do membro ao ponto de referência do grupo.
  double? distanciaAoGrupo(MembroGrupo membro) {
    final localizacao = membro.localizacao;
    final referencia = _pontoReferencia;

    if (localizacao == null || localizacao.semSinal || referencia == null) {
      return null;
    }

    return Geolocator.distanceBetween(
      referencia.latitude,
      referencia.longitude,
      localizacao.posicao.latitude,
      localizacao.posicao.longitude,
    );
  }

  bool estaAfastado(MembroGrupo membro) {
    if (membro.ehGuia) return false;

    final distancia = distanciaAoGrupo(membro);

    return distancia != null && distancia > distanciaMaximaGrupoMetros;
  }

  // ------------------------------------------------------------------
  // Ciclo de vida
  // ------------------------------------------------------------------

  void iniciar() {
    if (_iniciado || _libertado) return;

    _iniciado = true;
    _carregarParagens();
    _atualizar();
    _arrancarTemporizador();
  }

  void _arrancarTemporizador() {
    _temporizador?.cancel();
    _temporizador = Timer.periodic(_intervaloAtualizacao, (_) {
      _atualizar();
      _batimento();
    });
  }

  /// A app foi para segundo plano: deixa de consultar o servidor.
  void pausar() {
    _emPausa = true;
    _temporizador?.cancel();
    _temporizador = null;
  }

  void retomar() {
    if (!_iniciado || _libertado || _parado || !_emPausa) return;

    _emPausa = false;
    _atualizar();
    _arrancarTemporizador();
  }

  void _parar() {
    _parado = true;
    _temporizador?.cancel();
    _temporizador = null;
  }

  void _notificar() {
    if (!_libertado) notifyListeners();
  }

  @override
  void dispose() {
    _libertado = true;
    _temporizador?.cancel();
    _temporizador = null;

    // Ao sair do ecrã deixo de partilhar: a posição desaparece do mapa do grupo.
    if (_iniciado && _enviouAlgumaVez && !_parado) {
      unawaited(_ignorarErros(() => GrupoService.pararPartilha(edicaoId)));
    }

    super.dispose();
  }

  Future<void> _ignorarErros(Future<void> Function() acao) async {
    try {
      await acao();
    } catch (_) {
      // Melhor esforço: não há nada a fazer se falhar.
    }
  }

  // ------------------------------------------------------------------
  // Receber o estado do grupo
  // ------------------------------------------------------------------

  Future<void> _atualizar() async {
    if (_aAtualizar || _parado || _libertado) return;

    _aAtualizar = true;

    try {
      final estado = await GrupoService.obterGrupo(edicaoId);

      if (_libertado) return;

      _aplicar(estado);
      _falhasSeguidas = 0;
      _erro = null;
    } on GrupoException catch (erro) {
      if (_libertado) return;

      if (erro.fatal) {
        _erro = erro.mensagem;
        _parar();
      } else {
        _registarFalha();
      }
    } catch (_) {
      if (_libertado) return;

      _registarFalha();
    } finally {
      _aAtualizar = false;
      _notificar();
    }
  }

  void _registarFalha() {
    _falhasSeguidas++;

    if (_falhasSeguidas >= 2) {
      _erro = 'Sem ligação ao grupo. A tentar novamente...';
    }
  }

  void _aplicar(EstadoGrupo estado) {
    _ativo = estado.ativo;
    _meuId = estado.euId;
    _meuTipo = estado.euTipo;
    _ehStaff = estado.euEhStaff;
    _ehOrganizador = estado.euEhOrganizador;
    _membros = estado.membros;
    _alertas = estado.alertas;

    // Quem vai como passageiro começa sem partilhar (o telemóvel do condutor
    // já mostra o veículo), mas pode ligar a partilha quando quiser.
    if (!_partilhaDefinida) {
      _partilhaDefinida = true;
      _partilhar = estado.euTipo != 'Passageiro';

      final posicao = _ultimaPosicao;

      if (_partilhar && posicao != null) {
        _ultimoEnvio = null;
        _enviar(posicao);
      }
    }

    final novos = <AlertaGrupo>[];

    for (final alerta in estado.alertas) {
      final inedito = _alertasVistos.add(alerta.id);

      if (inedito && !_primeiraCarga && alerta.utilizadorId != _meuId) {
        novos.add(alerta);
      }
    }

    _primeiraCarga = false;

    if (!estado.ativo) {
      _erro = null;
      _parar();
    }

    for (final alerta in novos.reversed) {
      aoNovoAlerta?.call(alerta);
    }
  }

  Future<void> _carregarParagens() async {
    try {
      final paragens = await GrupoService.obterParagens(edicaoId);

      if (_libertado) return;

      _paragens = paragens;
      _notificar();
    } catch (_) {
      // As paragens são um extra: se falharem, o mapa continua a funcionar.
    }
  }

  // ------------------------------------------------------------------
  // Enviar a minha posição
  // ------------------------------------------------------------------

  void atualizarMinhaPosicao(Position posicao) {
    _ultimaPosicao = posicao;

    if (!_iniciado || _parado || _libertado || !_partilhar) return;
    if (posicao.accuracy > _precisaoMaximaMetros) return;

    final agora = DateTime.now();

    if (_ultimoEnvio != null &&
        agora.difference(_ultimoEnvio!) < _intervaloEnvio) {
      return;
    }

    _enviar(posicao);
  }

  // Quem está parado não gera posições novas; reenviamos a última para
  // continuar a aparecer como "online" no mapa dos outros.
  void _batimento() {
    final posicao = _ultimaPosicao;

    if (!_partilhar || posicao == null || _parado) return;
    if (posicao.accuracy > _precisaoMaximaMetros) return;

    final agora = DateTime.now();

    if (_ultimoEnvio == null ||
        agora.difference(_ultimoEnvio!) >= _intervaloBatimento) {
      _enviar(posicao);
    }
  }

  Future<void> _enviar(Position posicao) async {
    if (_aEnviar || _parado || _libertado) return;

    _aEnviar = true;
    _ultimoEnvio = DateTime.now();

    try {
      await GrupoService.enviarLocalizacao(
        edicaoId,
        latitude: posicao.latitude,
        longitude: posicao.longitude,
        precisao: posicao.accuracy,
        rumo: posicao.heading,
        velocidadeKmh: posicao.speed >= 0 ? posicao.speed * 3.6 : null,
      );

      _enviouAlgumaVez = true;
    } on GrupoException catch (erro) {
      if (erro.fatal && !_libertado) {
        _erro = erro.mensagem;
        _parar();
        _notificar();
      }
    } catch (_) {
      // Falhas de rede são temporárias: a próxima leitura tenta outra vez.
    } finally {
      _aEnviar = false;
    }
  }

  Future<void> definirPartilha(bool valor) async {
    _partilhaDefinida = true;

    if (_partilhar == valor) return;

    _partilhar = valor;
    _notificar();

    if (valor) {
      final posicao = _ultimaPosicao;

      if (posicao != null) {
        _ultimoEnvio = null;
        await _enviar(posicao);
      }
    } else {
      _enviouAlgumaVez = false;
      await _ignorarErros(() => GrupoService.pararPartilha(edicaoId));
    }
  }

  // ------------------------------------------------------------------
  // Alertas
  // ------------------------------------------------------------------

  /// Envia um alerta ao grupo. Lança [GrupoException] se falhar.
  Future<void> criarAlerta(TipoAlerta tipo, {String? mensagem}) async {
    final posicao = _ultimaPosicao;

    await GrupoService.criarAlerta(
      edicaoId,
      tipo,
      mensagem: mensagem,
      posicao: posicao == null
          ? null
          : LatLng(posicao.latitude, posicao.longitude),
    );

    await _atualizar();
  }

  /// Marca um alerta como resolvido. Lança [GrupoException] se falhar.
  Future<void> resolverAlerta(AlertaGrupo alerta) async {
    await GrupoService.resolverAlerta(edicaoId, alerta.id);

    _alertas = _alertas.where((a) => a.id != alerta.id).toList();
    _notificar();

    await _atualizar();
  }
}
