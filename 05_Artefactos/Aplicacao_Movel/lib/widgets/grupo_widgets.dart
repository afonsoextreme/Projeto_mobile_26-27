import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ridesync/models/grupo.dart';
import 'package:ridesync/services/grupo_controller.dart';
import 'package:ridesync/services/grupo_service.dart';
import 'package:ridesync/theme/app_theme.dart';

const _paleta = <Color>[
  Color(0xFF0EA5E9),
  Color(0xFF8B5CF6),
  Color(0xFF10B981),
  Color(0xFFEC4899),
  Color(0xFFF59E0B),
  Color(0xFF14B8A6),
  Color(0xFF6366F1),
];

const _castanho = Color(0xFF92400E);
const _laranjaAviso = Color(0xFFEA580C);

/// Cada pessoa tem sempre a mesma cor no mapa e na lista.
Color corDoMembro(int id) => _paleta[id.abs() % _paleta.length];

// ======================================================================
// Camadas do mapa (têm de ser filhas diretas do FlutterMap)
// ======================================================================

class MarcadoresMembros extends StatelessWidget {
  final GrupoController controller;
  final void Function(MembroGrupo membro) aoTocar;

  const MarcadoresMembros({
    super.key,
    required this.controller,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final marcadores = <Marker>[];

        for (final membro in controller.membros) {
          final localizacao = membro.localizacao;

          // A minha posição já é desenhada pelo próprio ecrã (círculo azul).
          if (localizacao == null || membro.id == controller.meuId) continue;

          marcadores.add(
            Marker(
              point: localizacao.posicao,
              width: 96,
              height: 76,
              child: _MarcadorMembro(
                membro: membro,
                afastado: controller.estaAfastado(membro),
                aoTocar: () => aoTocar(membro),
              ),
            ),
          );
        }

        return MarkerLayer(markers: marcadores, rotate: true);
      },
    );
  }
}

class MarcadoresAlertas extends StatelessWidget {
  final GrupoController controller;

  const MarcadoresAlertas({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final marcadores = <Marker>[];

        for (final alerta in controller.alertas) {
          final posicao = alerta.posicao;

          if (posicao == null) continue;

          marcadores.add(
            Marker(
              point: posicao,
              width: 72,
              height: 72,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => mostrarDetalhesAlerta(context, controller, alerta),
                child: _MarcadorAlerta(alerta: alerta),
              ),
            ),
          );
        }

        return MarkerLayer(markers: marcadores, rotate: true);
      },
    );
  }
}

class MarcadoresParagens extends StatelessWidget {
  final GrupoController controller;

  const MarcadoresParagens({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MarkerLayer(
          rotate: true,
          markers: [
            for (final paragem in controller.paragens)
              Marker(
                point: paragem.posicao,
                width: 38,
                height: 38,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _mostrarParagem(context, paragem),
                  child: Tooltip(
                    message: paragem.nome,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: _castanho, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 4),
                        ],
                      ),
                      child: Icon(paragem.icone, size: 18, color: _castanho),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Distintivo extends StatelessWidget {
  final IconData icone;
  final Color cor;

  const _Distintivo({required this.icone, required this.cor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: cor, width: 1.5),
      ),
      child: Icon(icone, size: 11, color: cor),
    );
  }
}

class _MarcadorMembro extends StatelessWidget {
  final MembroGrupo membro;
  final bool afastado;
  final VoidCallback aoTocar;

  const _MarcadorMembro({
    required this.membro,
    required this.afastado,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final semSinal = membro.localizacao?.semSinal ?? true;
    final cor = semSinal ? AppTheme.cinza : corDoMembro(membro.id);
    final icone = membro.iconeFuncao;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: aoTocar,
      child: Opacity(
        opacity: semSinal ? 0.65 : 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cor,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 6),
                        ],
                      ),
                      child: Text(
                        membro.iniciais,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  if (icone != null)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: _Distintivo(icone: icone, cor: cor),
                    ),
                  if (afastado)
                    const Positioned(
                      left: -6,
                      top: -6,
                      child: _Distintivo(
                        icone: Icons.warning_amber_rounded,
                        cor: _laranjaAviso,
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              bottom: 0,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 90),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 3),
                  ],
                ),
                child: Text(
                  membro.primeiroNome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.asfalto,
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

class _MarcadorAlerta extends StatelessWidget {
  final AlertaGrupo alerta;

  const _MarcadorAlerta({required this.alerta});

  @override
  Widget build(BuildContext context) {
    final cor = alerta.tipo.cor;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cor.withValues(alpha: 0.22),
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cor,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(color: Colors.black38, blurRadius: 6),
            ],
          ),
          child: Icon(alerta.tipo.icone, size: 22, color: Colors.white),
        ),
      ],
    );
  }
}

// ======================================================================
// Diálogos simples (paragem e alerta)
// ======================================================================

void _mostrarParagem(BuildContext context, ParagemPasseio paragem) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Row(
          children: [
            Icon(paragem.icone, color: _castanho),
            const SizedBox(width: 10),
            Expanded(child: Text(paragem.nome)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                paragem.tipo,
                paragem.localidade,
              ].where((parte) => parte.isNotEmpty).join(' · '),
            ),
            if (paragem.paragemMin != null) ...[
              const SizedBox(height: 8),
              Text('Paragem prevista: ${paragem.paragemMin} min'),
            ],
            if (paragem.descricao.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(paragem.descricao),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Fechar'),
          ),
        ],
      );
    },
  );
}

Future<void> _resolverComAviso(
  BuildContext context,
  GrupoController controller,
  AlertaGrupo alerta,
) async {
  final messenger = ScaffoldMessenger.of(context);

  try {
    await controller.resolverAlerta(alerta);
  } on GrupoException catch (erro) {
    messenger.showSnackBar(SnackBar(content: Text(erro.mensagem)));
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Não foi possível resolver o alerta.')),
    );
  }
}

void mostrarDetalhesAlerta(
  BuildContext context,
  GrupoController controller,
  AlertaGrupo alerta,
) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Row(
          children: [
            Icon(alerta.tipo.icone, color: alerta.tipo.cor),
            const SizedBox(width: 10),
            Expanded(child: Text(alerta.tipo.rotulo)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${alerta.nome} · ${formatarHa(alerta.segundos)}'),
            if (alerta.mensagem.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(alerta.mensagem),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Fechar'),
          ),
          if (controller.podeResolver(alerta))
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _resolverComAviso(context, controller, alerta);
              },
              child: const Text('Resolvido'),
            ),
        ],
      );
    },
  );
}

// ======================================================================
// Banner de alertas por cima do mapa
// ======================================================================

class BannerAlertas extends StatelessWidget {
  final GrupoController controller;
  final LatLng? Function() minhaPosicao;
  final void Function(LatLng posicao) aoFocar;

  const BannerAlertas({
    super.key,
    required this.controller,
    required this.minhaPosicao,
    required this.aoFocar,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final alertas = controller.alertas;

        if (alertas.isEmpty) return const SizedBox.shrink();

        final visiveis = alertas.take(2).toList();
        final restantes = alertas.length - visiveis.length;
        final eu = minhaPosicao();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final alerta in visiveis)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _CartaoAlerta(
                  alerta: alerta,
                  euId: controller.meuId,
                  distanciaMetros: eu == null ||
                          alerta.posicao == null ||
                          alerta.utilizadorId == controller.meuId
                      ? null
                      : Geolocator.distanceBetween(
                          eu.latitude,
                          eu.longitude,
                          alerta.posicao!.latitude,
                          alerta.posicao!.longitude,
                        ),
                  podeResolver: controller.podeResolver(alerta),
                  aoVer: alerta.posicao == null
                      ? null
                      : () => aoFocar(alerta.posicao!),
                  aoResolver: () =>
                      _resolverComAviso(context, controller, alerta),
                ),
              ),
            if (restantes > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '+$restantes ${restantes == 1 ? 'alerta' : 'alertas'}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CartaoAlerta extends StatelessWidget {
  final AlertaGrupo alerta;
  final int? euId;
  final double? distanciaMetros;
  final bool podeResolver;
  final VoidCallback? aoVer;
  final VoidCallback aoResolver;

  const _CartaoAlerta({
    required this.alerta,
    required this.euId,
    required this.distanciaMetros,
    required this.podeResolver,
    required this.aoVer,
    required this.aoResolver,
  });

  @override
  Widget build(BuildContext context) {
    final meu = alerta.utilizadorId == euId;

    final detalhes = <String>[
      if (alerta.mensagem.isNotEmpty) alerta.mensagem,
      formatarHa(alerta.segundos),
      if (distanciaMetros != null) 'a ${formatarDistancia(distanciaMetros!)}',
    ];

    return Material(
      color: alerta.tipo.cor,
      elevation: 4,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            Icon(alerta.tipo.icone, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${meu ? 'Tu' : alerta.nome} · ${alerta.tipo.rotulo}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detalhes.join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (aoVer != null)
              IconButton(
                tooltip: 'Ver no mapa',
                color: Colors.white,
                onPressed: aoVer,
                icon: const Icon(Icons.my_location),
              ),
            if (podeResolver)
              IconButton(
                tooltip: 'Marcar como resolvido',
                color: Colors.white,
                onPressed: aoResolver,
                icon: const Icon(Icons.check_circle_outline),
              ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Painel do grupo (lista de pessoas)
// ======================================================================

Future<void> mostrarPainelGrupo(
  BuildContext context, {
  required GrupoController controller,
  required LatLng? Function() minhaPosicao,
  required void Function(LatLng posicao) aoFocar,
  required VoidCallback aoMostrarTodos,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppTheme.branco,
    builder: (sheetContext) {
      return _PainelGrupo(
        controller: controller,
        minhaPosicao: minhaPosicao,
        aoFocar: (posicao) {
          Navigator.of(sheetContext).pop();
          aoFocar(posicao);
        },
        aoMostrarTodos: () {
          Navigator.of(sheetContext).pop();
          aoMostrarTodos();
        },
      );
    },
  );
}

class _Etiqueta extends StatelessWidget {
  final String texto;

  const _Etiqueta(this.texto);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.laranja.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: AppTheme.laranjaPressionado,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _PainelGrupo extends StatelessWidget {
  final GrupoController controller;
  final LatLng? Function() minhaPosicao;
  final void Function(LatLng posicao) aoFocar;
  final VoidCallback aoMostrarTodos;

  const _PainelGrupo({
    required this.controller,
    required this.minhaPosicao,
    required this.aoFocar,
    required this.aoMostrarTodos,
  });

  int _ordem(MembroGrupo membro) {
    if (membro.id == controller.meuId) return 0;

    final localizacao = membro.localizacao;

    if (localizacao == null) return 3;

    return localizacao.semSinal ? 2 : 1;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final alturaMaxima = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: alturaMaxima),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final eu = minhaPosicao();
            final membros = [...controller.membros]..sort((a, b) {
                final porOrdem = _ordem(a).compareTo(_ordem(b));
                return porOrdem != 0 ? porOrdem : a.nome.compareTo(b.nome);
              });

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Grupo', style: tema.textTheme.titleLarge),
                      ),
                      _Etiqueta('${controller.totalAPartilhar} a partilhar'),
                    ],
                  ),
                ),
                if (controller.erro != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      controller.erro!,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: AppTheme.erro,
                      ),
                    ),
                  ),
                SwitchListTile(
                  value: controller.partilhar,
                  onChanged: (valor) => controller.definirPartilha(valor),
                  activeThumbColor: AppTheme.laranja,
                  title: const Text('Partilhar a minha localização'),
                  subtitle: Text(
                    controller.meuTipo == 'Passageiro'
                        ? 'Vais no veículo de outra pessoa, por isso começas sem partilhar.'
                        : 'Só o grupo deste passeio vê a tua posição, e apenas enquanto o passeio estiver em curso.',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: membros.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'A carregar o grupo...',
                            textAlign: TextAlign.center,
                            style: tema.textTheme.bodySmall,
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: membros.length,
                          separatorBuilder: (context, indice) =>
                              const Divider(height: 1),
                          itemBuilder: (context, indice) {
                            return _TileMembro(
                              membro: membros[indice],
                              controller: controller,
                              minhaPosicao: eu,
                              aoFocar: aoFocar,
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton.icon(
                    onPressed: aoMostrarTodos,
                    icon: const Icon(Icons.zoom_out_map),
                    label: const Text('Ver todo o grupo no mapa'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TileMembro extends StatelessWidget {
  final MembroGrupo membro;
  final GrupoController controller;
  final LatLng? minhaPosicao;
  final void Function(LatLng posicao) aoFocar;

  const _TileMembro({
    required this.membro,
    required this.controller,
    required this.minhaPosicao,
    required this.aoFocar,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final localizacao = membro.localizacao;
    final souEu = membro.id == controller.meuId;
    final semSinal = localizacao?.semSinal ?? true;
    final afastado = controller.estaAfastado(membro);

    double? distancia;

    if (!souEu && localizacao != null && minhaPosicao != null) {
      distancia = Geolocator.distanceBetween(
        minhaPosicao!.latitude,
        minhaPosicao!.longitude,
        localizacao.posicao.latitude,
        localizacao.posicao.longitude,
      );
    }

    final velocidade = localizacao?.velocidadeKmh;
    final textoVeiculo = [
      if (membro.veiculoDescricao != null) membro.veiculoDescricao!,
      if (!semSinal && velocidade != null && velocidade >= 5)
        '${velocidade.round()} km/h',
    ].join(' · ');

    return ListTile(
      onTap: localizacao == null ? null : () => aoFocar(localizacao.posicao),
      leading: CircleAvatar(
        backgroundColor: semSinal ? AppTheme.cinza : corDoMembro(membro.id),
        foregroundColor: Colors.white,
        child: Text(membro.iniciais),
      ),
      title: Text(
        souEu ? '${membro.nome} (tu)' : membro.nome,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (membro.papel != null)
            Text(membro.papel!, style: tema.textTheme.bodySmall),
          if (textoVeiculo.isNotEmpty)
            Row(
              children: [
                Icon(
                  membro.ehMota ? Icons.two_wheeler : Icons.directions_car,
                  size: 14,
                  color: AppTheme.cinza,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    textoVeiculo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          if (afastado)
            const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: _laranjaAviso,
                ),
                SizedBox(width: 4),
                Text(
                  'Afastado do grupo',
                  style: TextStyle(
                    color: _laranjaAviso,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
        ],
      ),
      trailing: localizacao == null
          ? Text('Sem localização', style: tema.textTheme.bodySmall)
          : Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (distancia != null)
                  Text(
                    formatarDistancia(distancia),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                Text(
                  semSinal
                      ? 'Sem sinal · ${formatarHa(localizacao.segundos)}'
                      : formatarHa(localizacao.segundos),
                  style: tema.textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}

// ======================================================================
// Pedir ajuda ao grupo
// ======================================================================

Future<void> mostrarPedirAjuda(
  BuildContext context,
  GrupoController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppTheme.branco,
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _PedirAjuda(controller: controller),
      );
    },
  );
}

class _PedirAjuda extends StatefulWidget {
  final GrupoController controller;

  const _PedirAjuda({required this.controller});

  @override
  State<_PedirAjuda> createState() => _PedirAjudaState();
}

class _PedirAjudaState extends State<_PedirAjuda> {
  final _mensagemController = TextEditingController();

  TipoAlerta? _aEnviar;
  String? _erro;

  @override
  void dispose() {
    _mensagemController.dispose();
    super.dispose();
  }

  Future<void> _ligar112() async {
    try {
      final aberto = await launchUrl(Uri(scheme: 'tel', path: '112'));

      if (!aberto && mounted) {
        setState(() => _erro = 'Não foi possível abrir o telefone.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível abrir o telefone.');
      }
    }
  }

  Future<void> _enviar(TipoAlerta tipo) async {
    if (_aEnviar != null) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _aEnviar = tipo;
      _erro = null;
    });

    try {
      await widget.controller.criarAlerta(
        tipo,
        mensagem: _mensagemController.text,
      );

      messenger.showSnackBar(
        const SnackBar(content: Text('Alerta enviado ao grupo.')),
      );

      if (mounted) navigator.pop();
    } on GrupoException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível enviar o alerta.');
      }
    } finally {
      if (mounted) setState(() => _aEnviar = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pedir ajuda ao grupo', style: tema.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Todos recebem um alerta com a tua localização.',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              decoration: BoxDecoration(
                color: AppTheme.erro.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone_in_talk, color: AppTheme.erro),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Em caso de perigo real, liga primeiro para o 112.',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: AppTheme.asfalto,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _ligar112,
                    child: const Text('Ligar 112'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _mensagemController,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Mensagem (opcional)',
                hintText: 'Ex.: furo no pneu traseiro',
              ),
            ),
            for (final tipo in TipoAlerta.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: _aEnviar == null,
                onTap: _aEnviar == null ? () => _enviar(tipo) : null,
                leading: CircleAvatar(
                  backgroundColor: tipo.cor.withValues(alpha: 0.12),
                  child: Icon(tipo.icone, color: tipo.cor),
                ),
                title: Text(tipo.rotulo),
                subtitle: Text(tipo.descricao, style: tema.textTheme.bodySmall),
                trailing: _aEnviar == tipo
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Icon(Icons.chevron_right),
              ),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _erro!,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: AppTheme.erro,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
