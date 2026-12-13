import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ridesync/models/grupo.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ridesync/models/passeio.dart';
import 'package:ridesync/services/verificar_sessao.dart';
import 'package:ridesync/services/passeios_service.dart';
import 'package:http/http.dart' as http;
import 'package:ridesync/services/sessao_store.dart';
import 'package:ridesync/services/grupo_controller.dart';
import 'package:ridesync/widgets/grupo_widgets.dart';
import 'dart:math' as math;

class PasseioEmCursoScreen extends StatefulWidget{
  final Passeio passeio;

  const PasseioEmCursoScreen({
    super.key,
    required this.passeio,
  });

  @override
  State<PasseioEmCursoScreen> createState() =>
      _PasseioEmCursoScreenState();
  
}

class _PasseioEmCursoScreenState extends State<PasseioEmCursoScreen> 
    with WidgetsBindingObserver {
  bool _aTerminar = false;

  Passeio get passeio => widget.passeio;
  
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _subscricaoLocalizacao;

  LatLng? _minhaPosicao;
  double? _precisaoMetros;

  bool _aLocalizar = false;
  bool _mapaPronto = false;
  bool _aSeguirPosicao = true;
  double? _rumoGraus;

  static const double _precisaoMaximaMetros = 50;

  String? _erroLocalizacao;

  List<LatLng> _pontosPercurso = [];
  List<LatLng>_pontosRegresso = [];
  bool _aCarregarPercurso = false;
  bool _aCalcularRegresso = false;
  bool _aGuardarEstadoRapido = false;
  String? _erroPercurso;
  String? _erroRegresso;
  LatLng? _checkpoint;
  String? _checkpointNome;

  DateTime? _inicioDesvio;
  DateTime? _ultimoPedidoRegresso;
  DateTime? _ultimaPosicaoAvaliada;

  int _leiturasFora = 0;
  int _leiturasDentro = 0;
  int _versaoRegresso = 0;

  double? _distanciaKm;
  int? _duracaoMinutos;
  String? _partidaEncontrada;
  String? _destinoEncontrado;

  Timer? _timerEstadosGrupo;
  Timer? _timerAvisoEstadoGrupo;
  bool _aConsultarEstadosGrupo = false;
  Map<int, String>? _estadosGrupo;
  String? _avisoEstadoGrupo;
  late final GrupoController _grupo;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final edicaoId = passeio.id;
    _grupo = GrupoController(edicaoId:  edicaoId ?? 0);
    _grupo.aoNovoAlerta =_avisarNovoAlerta;

    if (edicaoId != null && edicaoId > 0) {
      _grupo.iniciar();
    }
    unawaited(_consultarEstadosGrupo());
    _timerEstadosGrupo = Timer.periodic(
      const Duration(seconds: 4), 
      (_) => unawaited(_consultarEstadosGrupo()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _grupo.retomar();
    } else if (state == AppLifecycleState.paused) {
      _grupo.pausar();
    }
  }

  Future<void> _consultarEstadosGrupo() async {
    final id = passeio.id;
    final token = SessaoStore.token;

    if (id == null ||
        !passeio.emCurso ||
        !(passeio.souOrganizador || passeio.inscrito) ||
        token == null ||
        token.isEmpty ||
        _aConsultarEstadosGrupo) {
      return;
    }

    _aConsultarEstadosGrupo = true;

    try {
      final estados = await PasseiosService.listarEstadosRapidos(id);
      if (!mounted || SessaoStore.token != token || passeio.id != id) return;

      final anteriores = _estadosGrupo;
      _estadosGrupo = {
        for (final registo in estados)
          registo['participacaoId'] as int: registo['estado'] as String,
      };

      // Ao abrir o ecrã, guarda os estados atuais sem mostrar avisos antigos.
      if (anteriores == null) return;

      for (final registo in estados) {
        final estado = registo['estado'] as String;
        if (anteriores[registo['participacaoId']] == estado) continue;

        final nome = registo['nome'] as String;
        final mensagem = switch (estado) {
          'em_andamento' => '$nome está em andamento.',
          'vou_parar' => '$nome vai parar.',
          'parado' => '$nome parou.',
          _ => null,
        };
        if (mensagem == null) continue;

        _timerAvisoEstadoGrupo?.cancel();
        setState(() {
          _avisoEstadoGrupo = mensagem;
        });
        _timerAvisoEstadoGrupo = Timer(const Duration(seconds: 6), () {
          if (!mounted) return;
          setState(() {
            _avisoEstadoGrupo = null;
          });
        });
        break;
      }
    } catch (erro) {
      debugPrint('Erro ao consultar estados do grupo: $erro');
    } finally {
      _aConsultarEstadosGrupo = false;
    }
  }


  ({double distancia, int segmento, double fracao}) _projetarNaLinha(
    LatLng posicao,
    List<LatLng> pontos,
  ) {
    var melhorDistancia = double.infinity;
    var melhorSegmento = 0;
    var melhorFracao = 0.0;

    final escalaLongitude =
        111320.0 * math.cos(posicao.latitude * math.pi / 180);
    const escalaLatitude = 111320.0;

    for (var i = 0; i < pontos.length - 1; i++) {
      final a = pontos[i];
      final b = pontos[i + 1];

      final ax = (a.longitude - posicao.longitude) * escalaLongitude;
      final ay = (a.latitude - posicao.latitude) * escalaLatitude;
      final bx = (b.longitude - posicao.longitude) * escalaLongitude;
      final by = (b.latitude - posicao.latitude) * escalaLatitude;

      final dx = bx - ax;
      final dy = by - ay;
      final comprimentoQuadrado = dx * dx + dy * dy;

      final fracao = comprimentoQuadrado == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / comprimentoQuadrado)
              .clamp(0.0, 1.0)
              .toDouble();
      
      final x = ax + fracao * dx;
      final y = ay + fracao * dy;
      final distancia = math.sqrt(x * x + y * y);

      if (distancia < melhorDistancia) {
        melhorDistancia = distancia;
        melhorSegmento = i;
        melhorFracao = fracao;
      } 
    }

    return (
      distancia: melhorDistancia,
      segmento: melhorSegmento,
      fracao: melhorFracao,
    );
  }

  LatLng _pontoDeRegresso(int segmento, double fracao) {
    final a = _pontosPercurso[segmento];
    final b = _pontosPercurso[segmento + 1];

    var atual = LatLng(
      a.latitude + (b.latitude - a.latitude) * fracao, 
      a.longitude + (b.longitude - a.longitude) * fracao
    );

    var metrosRestantes = 150.0;

    for (var i = segmento + 1; i < _pontosPercurso.length; i++) {
      final seguinte = _pontosPercurso[i];

      final metros = Geolocator.distanceBetween(
        atual.latitude,
        atual.longitude, 
        seguinte.latitude, 
        seguinte.longitude
      );

      if (metros > 0 && metros >= metrosRestantes) {
        final proporcao = metrosRestantes / metros;

        return LatLng(
          atual.latitude +
              (seguinte.latitude - atual.latitude) * proporcao, 
          atual.longitude +
              (seguinte.longitude - atual.longitude) * proporcao,
        );
      }

      metrosRestantes -= metros;
      atual = seguinte;
    }

    return _pontosPercurso.last;
  }

  void _aliviarDesvio(Position posicao) {
    if (!mounted || 
        !passeio.emCurso ||
        !SessaoStore.iniciada.value ||
        _pontosPercurso.length < 2) {
      return;
    }

    final agora = DateTime.now();

    if (!posicao.accuracy.isFinite ||
        posicao.accuracy <= 0 ||
        posicao.accuracy > 35 ||
        agora.difference(posicao.timestamp).abs() >
            const Duration(seconds: 15)) {
      _inicioDesvio = null;
      _leiturasFora = 0;
      _leiturasDentro = 0;
      return;
    }

    if (_ultimaPosicaoAvaliada != null &&
        !posicao.timestamp.isAfter(_ultimaPosicaoAvaliada!)) {
      return;
    }
    _ultimaPosicaoAvaliada = posicao.timestamp;

    final local = LatLng(posicao.latitude, posicao.longitude);
    final projecao = _projetarNaLinha(local, _pontosPercurso);

    if (projecao.distancia <= 30) {
      _leiturasDentro++;
      _leiturasFora = 0;
      _inicioDesvio = null;

      if (_leiturasDentro >= 2) {
        _versaoRegresso++;
        
        if (_pontosRegresso.isNotEmpty || _erroRegresso != null) {
          setState(() {
            _pontosRegresso = [];
            _erroRegresso = null;
          });
        }
      }
      return;
    }

    _leiturasDentro = 0;

    if (_pontosRegresso.length >= 2 && 
        _projetarNaLinha(local, _pontosRegresso).distancia <= 40) {
      _inicioDesvio = null;
      _leiturasFora = 0;
      return;
    }

    final limiteDesvio = math.max(60.0, posicao.accuracy * 2);

    if (projecao.distancia <= limiteDesvio) {
      _inicioDesvio = null;
      _leiturasFora = 0;
      return;
    }

    _inicioDesvio ??= agora;
    _leiturasFora++;

    if (_leiturasFora < 3 ||
        agora.difference(_inicioDesvio!) < const Duration(seconds: 8) ||
        _aCalcularRegresso) {
      return;
    }

    if (_ultimoPedidoRegresso != null &&
        agora.difference(_ultimoPedidoRegresso!) < 
            const Duration(seconds: 30)) {
      return;
    }

    final destino = _pontoDeRegresso(
      projecao.segmento, 
      projecao.fracao,
    );

    unawaited(_calcularRegresso(local, destino));
  }

  Future<void> _calcularRegresso(LatLng origem, LatLng destino) async {
    final id = passeio.id;
    final token = SessaoStore.token;

    if (id == null || token == null || token.isEmpty) return;

    final versao = ++_versaoRegresso;
    _ultimoPedidoRegresso = DateTime.now();

    setState(() {
      _aCalcularRegresso = true;
      _erroRegresso = null;
      _pontosRegresso = [];
    });

    try {
      final resposta = await http.post(
        Uri.parse(
          '${PasseiosService.baseUrl}/api/passeios/$id/regresso',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'origem': {
            'latitude': origem.latitude,
            'longitude': origem.longitude,
          },
          'destino': {
            'latitude': destino.latitude,
            'longitude': destino.longitude,
          },
        }),
      ).timeout(const Duration(seconds: 20));
      debugPrint('Regresso: HTTP ${resposta.statusCode}');

      if (!mounted ||
          versao != _versaoRegresso ||
          SessaoStore.token != token) {
        return;
      }

      if (resposta.statusCode!= 200) {
        throw Exception('HTTP ${resposta.statusCode}');
      }

      final dados = jsonDecode(
        utf8.decode(resposta.bodyBytes),
      ) as Map<String, dynamic>;

      final pontos = (dados['coordenadas'] as List<dynamic>)
          .map((item) {
            final par = item as List <dynamic>;
            return LatLng(
              (par[1] as num).toDouble(), 
              (par[0] as num).toDouble(),
            );
          })
          .toList();
      
      if (pontos.length < 2) {
        throw const FormatException('Regresso incompleto.');
      }

      final atual = _minhaPosicao;

      if (atual == null ||
          Geolocator.distanceBetween(
                origem.latitude, 
                origem.longitude, 
                atual.latitude, 
                atual.longitude,
              ) >
              100) {
          return;
        }

        setState(() {
          _pontosRegresso = pontos;
        });
    } catch (erro) {
      if (!mounted ||
          versao != _versaoRegresso||
          SessaoStore.token != token){
        return;
      }

      debugPrint('Erro ao calcular regresso: $erro');

      setState(() {
        _erroRegresso = 
            'Não foi possivel calcular o regresso .'
            'Vamos tentar novamente quando a localização atualizar.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _aCalcularRegresso = false;
        });
      }
    }
  }

  void _mostrarPercursoCompleto(){
    if(!_mapaPronto || _pontosPercurso.length < 2) return;

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([
          ..._pontosPercurso,
          ?_checkpoint,
        ]),
        padding: const EdgeInsets.all(40),
        maxZoom: 16,
      ),
    );
  }

  Future<void> _carregarPercurso() async {
    debugPrint('Percurso: botão acionado');
    if(_aCarregarPercurso) return;
    if(!verificarSessao(context)) return;

    final id = passeio.id;
    final token = SessaoStore.token;

    if (id == null || token == null || token.isEmpty) {
      setState(() {
        _erroPercurso =
            'Não foi possivel identificar o passeio ou a sessão.';
      });
      return;
    }

    setState(() {
      _aCarregarPercurso = true;
      _erroPercurso = null;
    });

    try {
      final resposta = await http.get(
        Uri.parse(
          '${PasseiosService.baseUrl}/api/passeios/$id/percurso',
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 45));

      debugPrint('Percurso: HTTP ${resposta.statusCode}');

      if (!mounted || SessaoStore.token != token) return;
      
      if (resposta.statusCode == 401) {
        throw Exception('A sessão expirou. Entra novamente');
      }

      final dados = jsonDecode(
        utf8.decode(resposta.bodyBytes),
      ) as Map<String, dynamic>;

      if (resposta.statusCode != 200) {
        throw Exception(
          dados['mensagem'] is String
              ? dados['mensagem'] as String
              : 'Não foi possivel calcular o passeio.',
        );
      }

      final coordenadas = dados['coordenadas'] as List<dynamic>;

      final pontos = coordenadas.map((item){
        final par = item as List<dynamic>;

        return LatLng(
          (par[1] as num).toDouble(),
          (par[0] as num).toDouble()
          );
      }).toList();

      if (pontos.length < 2) {
        throw Exception('O percurso recebido está incompleto.');
      }

      final partida = dados['partida'] as Map<String, dynamic>;
      final destino = dados['destino'] as Map<String, dynamic>;
      final checkpoint = dados['checkpoint'] as Map<String, dynamic>?;

      setState(() {
        _pontosPercurso = pontos;
        _checkpoint = checkpoint == null
            ? null
            : LatLng(
              (checkpoint['latitude'] as num).toDouble(), 
              (checkpoint['longitude'] as num).toDouble(),
            );
          _checkpointNome = checkpoint?['nome'] as String?;
        _distanciaKm =
            (dados['distanciaMetros'] as num).toDouble() / 1000;
        _duracaoMinutos =
            ((dados['duracaoSegundos'] as num) / 60).ceil();
        _partidaEncontrada = partida['nome'] as String;
        _destinoEncontrado = destino['nome'] as String;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        if (_aSeguirPosicao && _minhaPosicao != null) {
          _seguirPosicaoNoMapa();
        } else {
          _mostrarPercursoCompleto();
        }
      });
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _erroPercurso =
            'O cálculo demorou demasiado. Tenta novamente';
      });
    } catch (erro) {
      if (!mounted) return;
      
      debugPrint('Erro ao carregar percurso: $erro');

      setState(() {
        _erroPercurso = erro is FormatException ||
                erro is http.ClientException ||
                erro is TypeError
            ? 'Não foi possivel carregar o percurso. Tenta novamente.'
            : erro.toString().replaceFirst('Exception', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _aCarregarPercurso = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _timerEstadosGrupo?.cancel();
    _timerAvisoEstadoGrupo?.cancel();
    _subscricaoLocalizacao?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _grupo.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _avisarNovoAlerta(AlertaGrupo alerta) {
    if (!mounted) return;

    HapticFeedback.heavyImpact();

    final posicao = alerta.posicao;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: alerta.tipo.cor,
          duration: const Duration(seconds: 8),
          content: Text('${alerta.nome}: ${alerta.tipo.rotulo}'),
          action: posicao == null
              ? null
              :SnackBarAction(
                label: 'Ver', 
                onPressed: () => _focarNoMapa(posicao),
              ),
        )
      );
  }

  void _focarNoMapa(LatLng ponto) {
    if(!_mapaPronto) return;

    _aSeguirPosicao = false;
    _mapController.move(ponto, math.max(_mapController.camera.zoom, 15));
  }

  void _mostrarGrupoTodo() {
    if (!_mapaPronto) return;

    final pontos = <LatLng>[
      ?_minhaPosicao,
      for (final membro in _grupo.membros)
        if (membro.localizacao != null && membro.id != _grupo.meuId)
          membro.localizacao!.posicao,
    ];

    if (pontos.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ainda não há posicões suficientes para mostrar o grupo.'),
        ),
      );
      return;
    }
    _aSeguirPosicao = false;
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(pontos),
        padding: const EdgeInsets.all(70),
        maxZoom: 17,
      ),
    );
  }
    void _abrirPainelGrupo() {
      mostrarPainelGrupo(
        context, 
        controller: _grupo, 
        minhaPosicao: () => _minhaPosicao, 
        aoFocar: _focarNoMapa, 
        aoMostrarTodos: _mostrarGrupoTodo,
      );
    }

  void _receberPosicao(Position posicao){
    if(!mounted) return;

    _grupo.atualizarMinhaPosicao(posicao);
    final primeiraPosicao = _minhaPosicao == null;
    final rumo = posicao.heading;

    if (posicao.accuracy > 0 &&
        posicao.accuracy <= _precisaoMaximaMetros &&
        posicao.speed >= 2 &&
        rumo.isFinite &&
        rumo < 360) {
      _rumoGraus = rumo;
    }

    setState(() {
     _minhaPosicao = LatLng(posicao.latitude, posicao.longitude);
      _precisaoMetros = posicao.accuracy;
      _erroLocalizacao = null;
    });

    _seguirPosicaoNoMapa(aproximar: primeiraPosicao);
    _aliviarDesvio(posicao);
  }

  void _centrarMapa() {
    _aSeguirPosicao = true;
    _seguirPosicaoNoMapa(aproximar: true);
  }

  void _seguirPosicaoNoMapa({bool aproximar = false}) {
    final posicao = _minhaPosicao;
    if (!_mapaPronto || !_aSeguirPosicao || posicao == null) return;

    final zoomAtual = _mapController.camera.zoom;
    final zoom = aproximar ? math.max(17.0, zoomAtual) : zoomAtual;
    
    final rumo = _rumoGraus;
    if (rumo != null){
      _mapController.rotate(-rumo);
    }

    _mapController.move(posicao, zoom, offset: const Offset(0, 60));
  }


  Future<void> _ativarLocalizacao() async {
    if(_aLocalizar) return;

    setState(() {
      _aLocalizar = true;
      _erroLocalizacao = null;
    });

    try {
      await _subscricaoLocalizacao?.cancel();
      _subscricaoLocalizacao = null;

      if(!mounted) return;

      if (!kIsWeb) {
         final servicoAtivo =
             await Geolocator.isLocationServiceEnabled();
         if (!servicoAtivo) {
          throw Exception(
            'Ativa a localização nas definições do dispositivo'
            'e tenta novamente.',
          );
         }
       }

      var permissao = await Geolocator.checkPermission();

      if(!mounted) return;

      if(permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }

      if(!mounted) return;

      if(permissao == LocationPermission.deniedForever) {
        throw Exception(
          kIsWeb
              ? 'Permite a localização nas definições deste site '
                  'no navegador e tenta novamente.'
              : 'Permite o acesso a localização nas definições'
                  'da app e tenta novamente.',
        );
      }

      if(!kIsWeb && permissao == LocationPermission.denied) {
        throw Exception(
          'Precisamos da tua autorização para mostrar'
          'a tua posição no mapa.',
        );
      }

      final posicao = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );

      if(!mounted) return;

      _receberPosicao(posicao);
      _subscricaoLocalizacao = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(
        _receberPosicao,
        onError: (Object erro) {
          if(!mounted) return;

          setState(() {
            _minhaPosicao = null;
            _precisaoMetros = null;
            _erroLocalizacao =
                'A localização foi interrompida. '
                'A verifica as permissões e tenta novamente.';
          });
        },
        cancelOnError: false,
      );

      setState(() {
        _aLocalizar = false;
      });
      
      if (_pontosPercurso.isEmpty) {
        await _carregarPercurso();
      }

      if(!mounted) return;

      if (passeio.emCurso &&
          _pontosPercurso.length >= 2 &&
          !_aCalcularRegresso) {
        final posicaoAtual = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 20),
          ),
        );

        if(!mounted) return;

        _receberPosicao(posicaoAtual);

        if (posicaoAtual.accuracy > 0 &&
            posicaoAtual.accuracy <= 35) {
          final origem = LatLng(
            posicaoAtual.latitude, 
            posicaoAtual.longitude
          );

          final projecao = _projetarNaLinha(origem, _pontosPercurso);
          final limite = math.max(60.0, posicaoAtual.accuracy * 2);

          if (projecao.distancia > limite && !_aCalcularRegresso) {
            final destino = _pontoDeRegresso(
              projecao.segmento, 
              projecao.fracao,
            );

            await _calcularRegresso(origem, destino);

            if(!mounted) return;
          }
        }
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _centrarMapa();
        }
      });
    } on TimeoutException{
      if(!mounted) return;

      setState(() {
        _erroLocalizacao =
            'Não foi possivel obter a posição a tempo. '
            'Tenta novamente num local com melhor sinal.';
      });
    } catch (erro) {
      if(!mounted) return;

      setState(() {
        _erroLocalizacao = erro is PermissionDeniedException
            ? 'Permite o acesso à localização nas definições '
                'da app ou do navegador e tenta novamente.'
            : erro is LocationServiceDisabledException
                ? 'Ativa a localização do disposititvo e tenta novamente.'
                : erro.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if(mounted) {
        setState(() {
          _aLocalizar = false;
        });
      }
    }
  }

  Future<void> terminarPasseio() async {
    if(_aTerminar) return;
    if(!verificarSessao(context)) return;
    if(!passeio.souOrganizador || !passeio.emCurso) return;

    setState(() {
      _aTerminar = true;
    });

    try{
      final confirmar = await showDialog<bool>(
        context: context, 
        builder: (context) => AlertDialog(
          title: const Text('Terminar Passeio'),
          content: const Text(
            'Queres terminar este passeio?' 
            'Não poderá ser iniciado novamente.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false), 
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Terminar'),
            ),
          ],
        ),
      );

      if(!mounted || confirmar !=true) return;
      if(!verificarSessao(context)) return;

      final atualizado = await PasseiosService.alterarEstado(
        passeio, 
        EstadoPasseio.terminado,
      );

      if(!mounted) return;

      Navigator.of(context).pop(atualizado);
    } catch (erro) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possivel confirmar o fim do passseio. '
            '${erro.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if(mounted){
        setState(() {
          _aTerminar = false;
        });
      }
    }
  }

Future<void> escolherEstadoRapido() async {
  final id = passeio.id;
  if (id == null || _aGuardarEstadoRapido || !verificarSessao(context)) return;

  const opcoes = {
    'em_andamento' : 'Em andamento',
    'vou_parar': 'Vou parar',
    'parado': 'Estou parado',
  };

  final estado = await showModalBottomSheet(
    context: context, 
    builder: (contexto) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final opcao in opcoes.entries)
            ListTile(
              title: Text(opcao.value),
              onTap:() => Navigator.of(contexto).pop(opcao.key),
            ),
        ],
      ),
    ),
  );

  if (!mounted || estado == null || _aGuardarEstadoRapido) return;

  setState(() => _aGuardarEstadoRapido = true);
  
  try {
    await PasseiosService.guardarEstadoRapido(id, estado);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Estado atualizado: ${opcoes[estado]}.')),
    );
  
  } catch (erro) {
    if(!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(erro.toString().replaceFirst('Exception', ''))),
    );
  } finally {
    if(mounted) setState(() => _aGuardarEstadoRapido = false);
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Passeio em curso'),
        actions: [
          ListenableBuilder(
            listenable: _grupo, 
            builder: (context, _) {
              final total = _grupo.totalAPartilhar;

              return IconButton(
                tooltip: 'Grupo',
                onPressed: _abrirPainelGrupo, 
                icon: Badge(
                  isLabelVisible: total > 0,
                  label: Text('$total'),
                  child: const Icon(Icons.groups_outlined),
                ),
              );
            }
          ),
          IconButton(
            tooltip: _pontosPercurso.isEmpty
                ? 'Mostrar percurso'
                : 'Ver percurso completo',
            onPressed: _aCarregarPercurso
                ? null
                : _pontosPercurso.isEmpty
                    ? _carregarPercurso
                    : _mostrarPercursoCompleto, 
            icon: const Icon(Icons.alt_route),
          ),
          if (passeio.emCurso && (passeio.souOrganizador || passeio.inscrito))
          IconButton(
            tooltip: 'Alterar o meu estado',
            icon: const Icon(Icons.flag_outlined),
            onPressed: _aGuardarEstadoRapido ? null : escolherEstadoRapido, 
            ),
        ],
      ),
      floatingActionButton: passeio.emCurso
          ? FloatingActionButton.extended(
              heroTag: null,
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
              onPressed: () => mostrarPedirAjuda(context, _grupo),
              icon: const Icon(Icons.warning_amber_rounded), 
              label: const Text('Pedir Ajuda')
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            if (_avisoEstadoGrupo != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(_avisoEstadoGrupo!),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.route),
              title: Text(passeio.nome),
              subtitle: Text('${passeio.partida} -> ${passeio.destino}'),
            ),
            Padding(
              padding: const EdgeInsetsGeometry.fromLTRB(16, 0, 16, 12),
              child: Column(
                children: [
                  Text(
                    _minhaPosicao == null
                        ? 'Ativa a localização para veres a tua posição no mapa.'
                        : 'A tua posição está assinalada a azul. '
                            'Precisão aproximada: '
                            '${_precisaoMetros?.round() ?? 0} m.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _aLocalizar
                        ? null
                        : _minhaPosicao == null
                            ? _ativarLocalizacao
                            : _centrarMapa,
                    icon: const Icon(Icons.my_location), 
                    label: Text(
                      _aLocalizar
                          ? 'A obter localização...'
                          : _minhaPosicao == null
                              ? 'Ativar localização'
                              : 'Centrar na minha localização',
                    ),
                  ),
                  if (_erroLocalizacao != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _erroLocalizacao!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_aCarregarPercurso)
              const LinearProgressIndicator(),
            
            if (_erroPercurso != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _erroPercurso!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            if (_distanciaKm != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child:  Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_distanciaKm!.toStringAsFixed(1)} km'
                        ' · cerca de $_duracaoMinutos min',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ver locais encontrados',
                      icon: const Icon(Icons.info_outline),
                      onPressed: () {
                        showDialog<void>(
                          context: context, 
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Locais do percurso'),
                            content: SingleChildScrollView(
                              child: Text(
                                'Partida:\n$_partidaEncontrada\n\n'
                                'Destino:\n$_destinoEncontrado\n\n'
                                'Confirma que correspondem aos locais pretendidos. '
                                'O tempo indicado é uma estimativa.',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(), 
                                child: const Text('Fechar'),
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  ],
                ),
              ),
            if (_aCalcularRegresso)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'A procurar um caminho de regresso ao percurso...',
                  textAlign: TextAlign.center,
                ),
              ),
            
            if (_pontosRegresso.isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Laranja: percurso do passeio - Roxo: caminho de regresso',
                  textAlign: TextAlign.center,
                ),
              ),
            if (_erroRegresso != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  _erroRegresso!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
              BannerAlertas(
                controller: _grupo, 
                minhaPosicao: () => _minhaPosicao, 
                aoFocar: _focarNoMapa,
              ),
            Expanded(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const LatLng(38.48, -8.99),
                  initialZoom: 12,
                  minZoom: 3,
                  maxZoom: 18,
                  onPositionChanged: (_, temGesto){
                    if (temGesto) _aSeguirPosicao = false;
                  },
                  onMapReady: () {
                    _mapaPronto = true;

                    WidgetsBinding.instance.addPostFrameCallback((_){
                      if (!mounted) return;

                      if (_aSeguirPosicao && _minhaPosicao != null) {
                        _seguirPosicaoNoMapa(aproximar: true);
                      } else {
                        _mostrarPercursoCompleto();
                      }
                    });
                  }
                ),
                children: [
                  TileLayer(
                    urlTemplate: 
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'pt.ridesync.prototype',
                  ),
                  if(_pontosPercurso.length >= 2) ...[
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _pontosPercurso,
                          strokeWidth: 5,
                          color: Colors.deepOrange,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pontosPercurso.first,
                          width: 40,
                          height: 40,
                          child: const Tooltip(
                            message: 'Partida do percurso',
                            child: Icon(
                              Icons.trip_origin,
                              color: Colors.green,
                              size: 32,
                            ),
                          ),
                        ),
                        Marker(
                          point: _pontosPercurso.last,
                          width: 40,
                          height: 40, 
                          child: const Tooltip(
                            message: 'Destino do percurso',
                            child: Icon(
                              Icons.flag,
                              color: Colors.red,
                              size: 32,
                            ),
                          ),
                        ),

                        if (_checkpoint != null)
                          Marker(
                            point: _checkpoint!,
                            width: 40,
                            height: 40, 
                            child: Tooltip(
                              message: _checkpointNome ?? 'Checkpoint',
                              child: const Icon(
                                Icons.flag,
                                color: Colors.blue,
                                size: 32,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (_pontosRegresso.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _pontosRegresso,
                          strokeWidth: 6,
                          color: Colors.purple,
                        ),
                      ],
                    ),
                  MarcadoresParagens(controller: _grupo),
                  MarcadoresMembros(
                    controller: _grupo, 
                    aoTocar: (_) => _abrirPainelGrupo(),
                  ),
                  MarcadoresAlertas(controller: _grupo),
                  if(_minhaPosicao != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _minhaPosicao!,
                        width: 40,
                        height: 40, 
                        child: Tooltip(
                          message: 'A minha localização',
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.blue,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(
                        'OpenStreetMap contributors',
                        onTap: () {
                          launchUrl(
                            Uri.parse(
                              'https://www.openstreetmap.org/copyright',
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if(passeio.souOrganizador)
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _aTerminar ? null : terminarPasseio,
                    icon: const Icon(Icons.flag_outlined),
                    label: Text(
                      _aTerminar ?'Aguarda...' : 'Terminar Passeio',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}