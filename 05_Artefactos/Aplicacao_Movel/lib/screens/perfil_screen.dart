import 'package:flutter/material.dart';
import 'package:ridesync/services/perfil_service.dart';
import 'package:ridesync/services/sessao_store.dart';
import 'auth_screen.dart';

class PerfilScreen extends StatefulWidget{
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  Future<Map<String, dynamic>>? _estatisticas;
  String? _tokenEstatisticas;

  @override
  void initState() {
    super.initState();
    SessaoStore.iniciada.addListener(_aoMudarSessao);
    _prepararEstatisticas();
  }

  @override
  void dispose() {
    SessaoStore.iniciada.removeListener(_aoMudarSessao);
    super.dispose();
  }

  void _prepararEstatisticas() {
    final token = SessaoStore.token;

    if (!SessaoStore.iniciada.value ||
        token == null ||
        token.isEmpty) {
      _tokenEstatisticas = null;
      _estatisticas = null;
      return;
        }
        _tokenEstatisticas = token;
        _estatisticas = PerfilService.carregarEstatisticas(token);
  }

  void _aoMudarSessao() {
    if (!mounted) return;

    setState(_prepararEstatisticas);
  }

  void _atualizar() {
    setState(_prepararEstatisticas);
  }

  Future<void> abrirAutenticacao({
    bool registo = false,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AuthScreen(
          iniciarNoRegisto: registo,
        ),
      ),
    );
  }

  Widget _mostrarEstatisticas() {
    return FutureBuilder<Map<String,dynamic>>(
      key: ValueKey(_tokenEstatisticas),
      future: _estatisticas, 
      builder: (context, snapshot) {
        final aCarregar = 
            snapshot.connectionState == ConnectionState.waiting;
        
        return Column(
          children: [
            if (aCarregar)
              const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              )
            else if (snapshot.hasError)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  snapshot.error
                      .toString()
                      .replaceFirst('Exception', ''),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              )
            else if (snapshot.hasData)
              ..._cartoesEstatisticas(snapshot.data!),
              TextButton.icon(
                onPressed: aCarregar ? null : _atualizar,
                icon: const Icon(Icons.refresh), 
                label: const Text('Atualizar estatisticas'),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _cartoesEstatisticas(Map<String, dynamic> dados) {
    final total = (dados['passeiosTerminados'] as num).toInt();
    final distancia = (dados['distanciaKm'] as num).toDouble();
    final comDistancia = (dados['passeiosComDistancia'] as num).toInt();
    final semDistancia = (dados['passeiosSemDistancia'] as num).toInt();

    final textoDistancia = total == 0
        ? '0 km'
        : comDistancia == 0
            ? 'Sem dados'
            :'${distancia.toStringAsFixed(1)} km';
    
    return [
      Card(
        child: ListTile(
          leading: const Icon(Icons.speed),
          title: const Text('Distancia dos passeios'),
          subtitle: const Text(
            'Soma das distancias registadas nos registos terminados.',
          ),
          trailing: Text(textoDistancia),
        ),
      ),
      if (semDistancia > 0) 
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            semDistancia == 1
                ? 'Há 1 passeio terminado sem distancia registada.'
                : 'Há $semDistancia passeios terminados '
                    'sem distância registada.',
            textAlign: TextAlign.center,
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context){
    final temSessao = SessaoStore.iniciada.value;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: CircleAvatar(
            radius: 45,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: const Icon(
              Icons.person,
              size: 50,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          temSessao ? SessaoStore.nome : 'O meu perfil',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          temSessao
              ? SessaoStore.email
              : 'Entra ou cria conta para organizar e participar '
                  'em passeios.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        if(!temSessao) ...[
          FilledButton.icon(
            onPressed: () => abrirAutenticacao(),
            icon: const Icon(Icons.login), 
            label: const Text('Entrar'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => abrirAutenticacao(registo: true),
            icon: const Icon(Icons.person_add_outlined), 
            label: const Text('Criar conta'),
          ),
        ] else ...[
          _mostrarEstatisticas(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: SessaoStore.sair,
            icon: const Icon(Icons.logout), 
            label: const Text('Terminar sessão'),
          ),
        ],
      ],
    );
  }
}