import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ridesync/models/passeio.dart';
import 'package:ridesync/services/verificar_sessao.dart';
import 'package:ridesync/services/passeios_service.dart';
import 'package:http/http.dart' as http;
import 'package:ridesync/services/sessao_store.dart';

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

class _PasseioEmCursoScreenState extends State<PasseioEmCursoScreen> {
  bool _aTerminar = false;

  Passeio get passeio => widget.passeio;
  
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _subscricaoLocalizacao;

  LatLng? _minhaPosicao;
  double? _precisaoMetros;

  bool _aLocalizar = false;
  bool _mapaPronto = false;

  String? _erroLocalizacao;

  List<LatLng> _pontosPercurso = [];
  bool _aCarregarPercurso = false;
  String? _erroPercurso;

  double? _distanciaKm;
  int? _duracaoMinutos;
  String? _partidaEncontrada;
  String? _destinoEncontrado;

  void _mostrarPercursoCompleto(){
    if(!_mapaPronto || _pontosPercurso.length < 2) return;

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(_pontosPercurso),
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

      setState(() {
        _pontosPercurso = pontos;
        _distanciaKm =
            (dados['distanciaMetros'] as num).toDouble() / 1000;
        _duracaoMinutos =
            ((dados['duracaoSegundos'] as num) / 60).ceil();
        _partidaEncontrada = partida['nome'] as String;
        _destinoEncontrado = destino['nome'] as String;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mostrarPercursoCompleto();
      });
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _erroPercurso =
            'O cálculo demorou demasiado. Tenta novamente';
      });
    } catch (erro) {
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
    _subscricaoLocalizacao?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _receberPosicao(Position posicao){
    if(!mounted) return;

    final primeiraPosicao = _minhaPosicao == null;

    setState(() {
     _minhaPosicao = LatLng(
        posicao.latitude, 
        posicao.longitude,
      );
      _precisaoMetros = posicao.accuracy;
      _erroLocalizacao = null;
    });

    if (primeiraPosicao) {
      _centrarMapa();
    }
  }

  void _centrarMapa() {
    final posicao = _minhaPosicao;

    if (!_mapaPronto || posicao == null) return;

    _mapController.move(posicao, 16);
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
      
      if (_pontosPercurso.isEmpty) {
        await _carregarPercurso();
      }

      if(!mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          _centrarMapa();
        }
      });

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
        cancelOnError: true,
      );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Passeio em curso'),
        actions: [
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
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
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
            Expanded(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const LatLng(38.48, -8.99),
                  initialZoom: 12,
                  minZoom: 3,
                  maxZoom: 18,
                  onMapReady: () {
                    _mapaPronto = true;

                    WidgetsBinding.instance.addPostFrameCallback((_){
                      if (!mounted) return;

                      if (_pontosPercurso.isNotEmpty) {
                        _mostrarPercursoCompleto();
                      } else {
                        _centrarMapa();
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
                      ],
                    ),
                  ],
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