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

  Future <void> _terminarSessao() async {
    if(!SessaoStore.iniciada.value) return;
    
    try {
      await SessaoStore.sair();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possivel terminar a sessão. Tenta novamente.'),
        ),
      );
      return;
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: Colors.white,
              ),
              SizedBox(width: 12),
              Expanded(child: Text('Sessao terminada.'),
              ),
            ],
          ),
          duration: Duration(seconds: 3),
        )
      );
  }

  @override
  Widget build(BuildContext context){
    final temSessao = SessaoStore.iniciada.value;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(
                    begin: 0.85,
                    end: 1.0,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: CircleAvatar(
              key: ValueKey<bool>(temSessao),
              radius: 45,
              backgroundColor: temSessao 
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Icon(
                temSessao
                    ? Icons.person
                    : Icons.person_outline,
                size: 50,
                color: temSessao
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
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
            onPressed: _terminarSessao,
            icon: const Icon(Icons.logout), 
            label: const Text('Terminar sessão'),
          ),
        ],
      ],
    );
  }
}