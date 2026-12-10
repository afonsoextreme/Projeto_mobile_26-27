import 'package:flutter/material.dart';
import 'dart:async';
import 'package:ridesync/models/passeio.dart';
import 'package:ridesync/models/veiculo.dart';
import 'package:ridesync/services/garagem_store.dart';
import 'package:ridesync/services/verificar_sessao.dart';
import 'passeio_em_curso_screen.dart';
import 'package:ridesync/services/passeios_service.dart';
import 'package:qr_flutter/qr_flutter.dart';

class DetalhesPasseioScreen extends StatefulWidget {
  final Passeio passeio;
  final ValueChanged<Passeio> onAtualizar;

  const DetalhesPasseioScreen({
    super.key,
    required this.passeio,
    required this.onAtualizar,
  });

  @override
  State<DetalhesPasseioScreen> createState() => _DetalhesPasseioScreenState();
}

  class _DetalhesPasseioScreenState extends State<DetalhesPasseioScreen> {
    late Passeio passeio;
    bool _aIniciar = false;
    bool _aGuardarInscricao = false;
    bool _aGerarConvite = false;
    Timer? _timerParticipantes;
    bool _aConsultarPartipantes = false;

    Veiculo? get _veiculoSelecionado => passeio.veiculoSelecionado;
    int get participantes => passeio.participantes;

    @override
    void initState(){
      super.initState();
      passeio = widget.passeio;

      if (passeio.id != null && (passeio.agendado || passeio.emCurso)) {
        _timerParticipantes = Timer.periodic(
          const Duration(seconds: 5),
          (_) => _atualizarParticipantes(), 
          );
      }
    }

    @override
    void dispose() {
      _timerParticipantes?.cancel();
      super.dispose();
    }

    void atualizarPasseio(Passeio atualizado) {
      setState(() {
        passeio = atualizado;
      });

      widget.onAtualizar(atualizado);
    }

    Future <void> confirmarParticipacao() async {
      if(_aGuardarInscricao || !verificarSessao(context)) return;
      if(!passeio.agendado || passeio.inscrito || passeio.souOrganizador){
       return;
      }

      if(passeio.participantes >= passeio.limiteParticipantes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Este Passeio ja está lotado')),
        );
        return;
      }

      final veiculo = _veiculoSelecionado;

      if(veiculo == null || 
         veiculo.id == null ||
         !GaragemStore.veiculos.any((item) => item.id == veiculo.id)){
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Escolhe um veiculo disponível na tua garagem.'),
          ),
        );
        return;
      }

      await _guardarInscricao(veiculo, 'Participação confirmada!');      
    }

    Future<void> cancelarParticipacao() async {
      if(_aGuardarInscricao || !verificarSessao(context)) return;
      if(!passeio.inscrito || !passeio.agendado || passeio.souOrganizador) {
        return;
      }

      await _guardarInscricao(null, 'Participação Cancelada.');
    }

    Future<void> _atualizarParticipantes() async {
      final id = passeio.id;
      final estadoAntesDoPedido = passeio.estado;

      if (!mounted ||
          id == null ||
          _aConsultarPartipantes ||
          _aIniciar ||
          (!passeio.agendado && !passeio.emCurso)) {
        return;
      }

      _aConsultarPartipantes = true;
      try {
        final lista = await PasseiosService.listarPasseios();
        
        if (!mounted || _aIniciar || passeio.estado != estadoAntesDoPedido) {
          return;
        } 

        for (final remoto in lista) {
          if (remoto.id != id) continue;

          if (remoto.estado != passeio.estado || 
              remoto.participantes != passeio.participantes) {
            atualizarPasseio(
              passeio.copywith(
                estado: remoto.estado,
                participantesBase: remoto.participantes,
              ),
            );
          }
          break;
        } 
      } catch (erro) {
        debugPrint('Erro ao atualizar o passeio: $erro');
      } finally {
        _aConsultarPartipantes = false;
      }
    }

    Future<void> _guardarInscricao(Veiculo? veiculo, String mensagem) async{
      if (_aGuardarInscricao) return;

      setState(() => _aGuardarInscricao = true);

      try {
        final atualizado = await PasseiosService.alterarInscricao(
         passeio,
         veiculo: veiculo,
        );

        if (!mounted) return;
        atualizarPasseio(atualizado);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensagem)),
        );
      } catch (erro) {
        if(!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(erro.toString().replaceFirst('Exception: ', '')),
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _aGuardarInscricao = false);
        }
      }
    }

    Future<void> _mostrarConvite() async {
      final id = passeio.id;

      if (_aGerarConvite || id == null) return;
      if (!verificarSessao(context)) return;

      setState(() => _aGerarConvite = true);

      try {
        final qr = await PasseiosService.gerarConvite(id);

        if(!mounted) return;

        await showDialog<void>(
          context: context, 
          builder: (context) => AlertDialog(
            title: const Text('Convite para o passeio'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: QrImageView(
                      data: qr,
                      size: 200,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const Text('Lê este QR na opção Ler Convite QR do RideSync.'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(), 
                child: const Text('Fechar'),
              ),
            ],
          ),
        );
      } catch (erro) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(erro.toString().replaceFirst('Exception:', ''))),
        );
      } finally {
        if (mounted) setState(() => _aGerarConvite = false);
      }
    }

    Future<void> iniciarPasseio() async {
      if(_aIniciar) return;
      if(!verificarSessao(context)) return;
      if(!passeio.souOrganizador || !passeio.agendado) return;

      setState(() {
        _aIniciar = true;
      });

      var abrirMapa = false;
      
      try {
          final confirmar = await showDialog<bool>(
          context: context, 
          builder: (context) => AlertDialog(
            title: const Text('Iniciar Passeio'),
            content: Text(
              'Queres iniciar "${passeio.nome}"?'
              'As novas inscrições serão encerradas.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false), 
                child: const Text('Voltar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true), 
                child: const Text('Iniciar'),
              ),
            ],
          ),
        );

        if(!mounted || confirmar != true) return;
        if(!verificarSessao(context)) return;

        final atualizado = await PasseiosService.alterarEstado(
          passeio, 
          EstadoPasseio.emCurso,
        );

        if(!mounted) return;

        atualizarPasseio(atualizado);
        abrirMapa = true;
      } catch (erro) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possivel confirmar o início do passeio'
              '${erro.toString().replaceFirst('Exception', '')}',
            ), 
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _aIniciar = false;
          });
        }
      }

      if (mounted && abrirMapa) {
        await abrirPasseioEmCurso();
      }
    }
    
    Future<void> abrirPasseioEmCurso() async {
        if(!verificarSessao(context)) return;
        if(!passeio.emCurso) return;
        if(!passeio.souOrganizador && !passeio.inscrito) return;

        final atualizado = await Navigator.of(context).push<Passeio>(
          MaterialPageRoute(
            builder: (context) => PasseioEmCursoScreen(passeio: passeio),
          ),
        );

        if(!mounted || atualizado == null) return;

        atualizarPasseio(atualizado);
      }

  String formatarData(DateTime data) {
    String doisDigitos(int numero) => numero.toString().padLeft(2, '0');

    return '${doisDigitos(data.day)}/${doisDigitos(data.month)}/'
        '${data.year} : '
        '${doisDigitos(data.hour)}:${doisDigitos(data.minute)}';
  }

  Widget informacao({
    required IconData icon,
    required String titulo,
    required String valor,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon),
        title: Text(titulo),
        subtitle: Text(valor),
      ),
    );
  }

  Future<void> escolherVeiculo() async{
    if(!verificarSessao(context)) return;
    if(!passeio.agendado) return;

    try{
      await GaragemStore.carregar();
    } catch (erro) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro.toString())),
      );
      return;
    }

    if (!mounted) return;

    if(GaragemStore.veiculos.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Adiciona primeiro um carro ou mota na Garagem',
          ),
        ),
      );
      return;
    }

    final escolhido = await showModalBottomSheet<Veiculo>(
      context: context,
      showDragHandle: true, 
      builder: (context){
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text(
                'Escoher veiculo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ...GaragemStore.veiculos.map(
                (veiculo) => ListTile(
                  leading: Icon(
                    veiculo.tipo == 'Carro'
                        ? Icons.directions_car
                        : Icons.two_wheeler,
                  ),
                  title: Text(
                    '${veiculo.marca} ${veiculo.modelo}',
                  ),
                  subtitle: Text(veiculo.matricula),
                  trailing: veiculo.id != null &&
                          veiculo.id == _veiculoSelecionado?.id
                      ? const Icon(Icons.check)
                      : null,
                  onTap: (){
                    Navigator.of(context).pop(veiculo);
                  },
                ),
              ),
            ],
          ),
        );
      }
    );

    if(!mounted || escolhido == null) return;

    if(passeio.inscrito && !passeio.souOrganizador) {
      await _guardarInscricao(escolhido, 'Veiculo atualizado');
      return;
    }
    atualizarPasseio(passeio.copywith(veiculoSelecionado: escolhido),);
  }

  void mostrarParticipantes() {
    final id = passeio.id;
    if (id == null || !verificarSessao(context)) return;

    Future<List<Map<String, dynamic>>>? pedido;
    showDialog(
      context: context, 
      builder: (_) {
        return AlertDialog(
          title: const Text('Participantes confirmados'),
          content: SizedBox(
            width: 360,
            height: 280,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: pedido ??= PasseiosService.listarParticipantes(id), 
              builder: (context, snapshot) {
                if (snapshot.hasError){
                  return const Center(
                    child: Text('Não foi possivel carregar a lista'),
                  );
                }

                final lista = snapshot.data;
                if (lista == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (lista.isEmpty) {
                  return const Center(
                    child: Text('Ainda não há participantes confirmados'),
                  );
                }

                return ListView.builder(
                  itemCount: lista.length,
                  itemBuilder: (_, indice) {
                    final participante = lista[indice];
                    final papel = participante['papel'] as String;
                    final estado = switch (participante['estadoRapido']) {
                      'em_andamento' => 'Em andamento',
                      'vou_parar' => 'Vou parar',
                      'parado' => 'Estou parado',
                      _ => null,
                    };
                    return ListTile(
                      title: Text(participante['nome'] as String),
                      subtitle: Text(estado == null ? papel : '$papel · $estado'),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final descricao = passeio.descricao.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do Passeio')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              passeio.nome,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  passeio.cancelado
                      ? Icons.cancel_outlined
                      : passeio.terminado
                          ? Icons.flag_outlined
                          : passeio.emCurso
                              ? Icons.navigation_outlined
                              : Icons.schedule,
                  color: passeio.cancelado ? Colors.redAccent : Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  passeio.estadoTexto,
                  style: const TextStyle(fontWeight: FontWeight.bold,),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Descrição',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              descricao.isEmpty ? 'Este passeio não tem descrição.' : descricao,
            ),
            const SizedBox(height: 24),
            informacao(
              icon: Icons.trip_origin,
              titulo: 'Local de Partida',
              valor: passeio.partida,
            ),
            informacao(
              icon: Icons.location_on_outlined,
              titulo: 'Destino',
              valor: passeio.destino,
            ),
            if (passeio.checkpointNome != null)
              informacao(
                icon: Icons.flag_outlined, 
                titulo: 'Checkpoint', 
                valor: passeio.checkpointNome!,
              ),
            informacao(
              icon: Icons.calendar_month,
              titulo: 'Data e hora',
              valor: formatarData(passeio.dataHora),
            ),
            informacao(
              icon: Icons.groups_outlined,
              titulo: 'Participantes',
              valor:
                  '$participantes / '
                  '${passeio.limiteParticipantes} participantes',
            ),
            if (passeio.souOrganizador && passeio.id != null)
              TextButton.icon(
                onPressed: mostrarParticipantes,
                icon: const Icon(Icons.groups_outlined), 
                label: const Text('Ver participantes'),
              ),
            if(_veiculoSelecionado != null)
              informacao(
                icon: _veiculoSelecionado!.tipo == 'Carro'
                    ? Icons.directions_car
                    : Icons.two_wheeler,
                titulo: 'Veiculo escolhido', 
                valor:  '${_veiculoSelecionado!.marca}'
                    '${_veiculoSelecionado!.modelo}\n'
                    '${_veiculoSelecionado!.matricula}',
              ),

              if(passeio.agendado)
                FilledButton.icon(
                  onPressed: _aGuardarInscricao ? null : escolherVeiculo, 
                  icon: const Icon(Icons.directions_car_outlined),
                  label: Text(
                    _veiculoSelecionado == null
                        ? 'Escolher Veiculo'
                        : 'Alterar Veiculo',
                  ),
                ),
              const SizedBox(height: 12),

              if(passeio.souOrganizador)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'És o organizador deste passeio.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              if(passeio.agendado && !passeio.souOrganizador)
                if(passeio.inscrito)
                  OutlinedButton.icon(
                    onPressed: _aGuardarInscricao ? null : cancelarParticipacao,
                    icon: const Icon(Icons.person_remove_outlined), 
                    label: Text('Cancelar Participação'),
                  )
                else
                  FilledButton.icon(
                    onPressed: _aGuardarInscricao || participantes >= passeio.limiteParticipantes
                        ? null
                        :confirmarParticipacao,
                    icon: const Icon(Icons.person_add_outlined), 
                    label: Text(
                      participantes >= passeio.limiteParticipantes
                          ? 'Passeio lotado'
                          : 'Confirmação Participação',
                    ),
                  ),
              if (passeio.inscrito &&
                  !passeio.souOrganizador &&
                  passeio.agendado)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'A tua participação está confirmada.',
                    style: TextStyle(color: Colors.green),
                  ),
                ),
              
              if (passeio.souOrganizador && passeio.agendado)
                OutlinedButton.icon(
                  onPressed: _aGerarConvite ? null :_mostrarConvite, 
                  icon: const Icon(Icons.qr_code),
                  label: const Text('Gerar QR de convite'),
                ),

              if (passeio.souOrganizador && passeio.agendado)
                FilledButton.icon(
                  onPressed: _aIniciar ? null : iniciarPasseio, 
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Iniciar Passeio'),
                ),
              
              if (passeio.emCurso &&
                  (passeio.souOrganizador || passeio.inscrito))
                FilledButton.icon(
                  onPressed: abrirPasseioEmCurso,
                  icon: const Icon(Icons.map_outlined), 
                  label: const Text('Ver Passeio em curso'),
                ),
              if (passeio.emCurso &&
                  !passeio.souOrganizador &&
                  !passeio.inscrito)
                const Text('Este Passeio já começou. As inscrições estão encerradas.'),
              
              if (passeio.terminado)
                const Text('Este passeio terminou'),
              
              if (passeio.cancelado)
                const Text(
                  'Este Passeio foi cancelado.',
                  style: TextStyle(color: Colors.redAccent),
                ),
          ],
        ),
      ),
    );
  }
}
