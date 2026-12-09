import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ridesync/services/auth_service.dart';
import 'package:ridesync/theme/app_theme.dart';

enum _Passo { email, codigo, password, sucesso }

const _verde = Color(0xFF16A34A);
const _amarelo = Color(0xFFF59E0B);

/// Recuperação de palavra-passe em 3 passos:
/// 1) email  ->  2) código de 6 dígitos  ->  3) nova palavra-passe.
///
/// Ao terminar com sucesso faz `pop` com o email da conta.
class RecuperarPasswordScreen extends StatefulWidget {
  final String emailInicial;

  const RecuperarPasswordScreen({
    super.key,
    this.emailInicial = '',
  });

  @override
  State<RecuperarPasswordScreen> createState() =>
      _RecuperarPasswordScreenState();
}

class _RecuperarPasswordScreenState extends State<RecuperarPasswordScreen>
    with SingleTickerProviderStateMixin {
  static const _segundosReenvio = 60;

  final _formEmailKey = GlobalKey<FormState>();
  final _formPasswordKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _codigoController = TextEditingController();
  final _codigoFocus = FocusNode();
  final _passwordController = TextEditingController();
  final _confirmarController = TextEditingController();

  late final AnimationController _abanar;
  Timer? _temporizador;

  _Passo _passo = _Passo.email;
  bool _aEnviar = false;
  bool _erroCodigo = false;
  bool _ocultarPassword = true;
  bool _ocultarConfirmacao = true;
  int _segundosRestantes = 0;
  String _emailEnviado = '';
  String? _token;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.emailInicial;
    _abanar = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _codigoController.addListener(_aoMudarCodigo);
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _abanar.dispose();
    _codigoController.removeListener(_aoMudarCodigo);
    _emailController.dispose();
    _codigoController.dispose();
    _codigoFocus.dispose();
    _passwordController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // Utilitários
  // ------------------------------------------------------------------

  void _mostrarMensagem(String mensagem) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(mensagem),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _iniciarContagem() {
    _temporizador?.cancel();
    setState(() => _segundosRestantes = _segundosReenvio);

    _temporizador = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_segundosRestantes <= 1) {
        timer.cancel();
        setState(() => _segundosRestantes = 0);
      } else {
        setState(() => _segundosRestantes--);
      }
    });
  }

  String get _contagemFormatada {
    final minutos = _segundosRestantes ~/ 60;
    final segundos = (_segundosRestantes % 60).toString().padLeft(2, '0');
    return '$minutos:$segundos';
  }

  String? _validarEmail(String? valor) {
    final email = valor?.trim() ?? '';

    if (email.isEmpty) {
      return 'Introduz o teu email.';
    }

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Introduz um email válido.';
    }

    return null;
  }

  String? _validarPassword(String? valor) {
    if (valor == null || valor.isEmpty) {
      return 'Introduz a nova palavra-passe.';
    }

    if (valor.length < 8) {
      return 'Utiliza pelo menos 8 caracteres.';
    }

    if (utf8.encode(valor).length > 72) {
      return 'A palavra-passe é demasiado longa.';
    }

    return null;
  }

  int _forcaPassword(String p) {
    var forca = 0;

    if (p.length >= 8) forca++;
    if (RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p)) forca++;
    if (RegExp(r'\d').hasMatch(p)) forca++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) forca++;

    return p.length < 8 ? math.min(forca, 1) : forca;
  }

  // ------------------------------------------------------------------
  // Ações
  // ------------------------------------------------------------------

  Future<void> _pedirCodigo({bool reenvio = false}) async {
    if (_aEnviar) return;
    if (!reenvio && !(_formEmailKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _aEnviar = true);

    try {
      final email = reenvio ? _emailEnviado : _emailController.text.trim();

      await AuthService.pedirCodigoRecuperacao(email);

      if (!mounted) return;

      _emailEnviado = email;
      _iniciarContagem();

      if (reenvio) {
        _mostrarMensagem('Enviámos-te um novo código.');
      } else {
        _codigoController.clear();

        setState(() {
          _erroCodigo = false;
          _passo = _Passo.codigo;
        });
      }
    } on AuthException catch (erro) {
      _mostrarMensagem(erro.mensagem);
    } catch (_) {
      _mostrarMensagem('Ocorreu um erro. Tenta novamente.');
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
  }

  void _aoMudarCodigo() {
    if (!mounted) return;

    final codigo = _codigoController.text;

    setState(() {
      if (codigo.length < 6) _erroCodigo = false;
    });

    if (_passo == _Passo.codigo && codigo.length == 6 && !_aEnviar) {
      _verificarCodigo();
    }
  }

  Future<void> _verificarCodigo() async {
    final codigo = _codigoController.text;

    if (_aEnviar || codigo.length != 6) return;

    setState(() => _aEnviar = true);

    try {
      final token = await AuthService.verificarCodigoRecuperacao(
        email: _emailEnviado,
        codigo: codigo,
      );

      if (!mounted) return;

      FocusScope.of(context).unfocus();
      _temporizador?.cancel();

      setState(() {
        _token = token;
        _passo = _Passo.password;
      });
    } on AuthException catch (erro) {
      _falhaNoCodigo(codigo, erro.mensagem);
    } catch (_) {
      _falhaNoCodigo(codigo, 'Ocorreu um erro. Tenta novamente.');
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
  }

  void _falhaNoCodigo(String codigo, String mensagem) {
    if (!mounted) return;

    setState(() => _erroCodigo = true);
    HapticFeedback.heavyImpact();
    _abanar.forward(from: 0);
    _mostrarMensagem(mensagem);

    Future<void>.delayed(const Duration(milliseconds: 700), () {
      // Só limpa se o utilizador ainda não mexeu no campo.
      if (mounted && _codigoController.text == codigo) {
        _codigoController.clear();
      }
    });
  }

  Future<void> _colarCodigo() async {
    final dados = await Clipboard.getData(Clipboard.kTextPlain);
    final texto = (dados?.text ?? '').replaceAll(RegExp(r'\s'), '');
    final codigo = RegExp(r'\d{6}').firstMatch(texto)?.group(0);

    if (!mounted) return;

    if (codigo == null) {
      _mostrarMensagem('Não encontrámos um código de 6 dígitos copiado.');
      return;
    }

    _codigoController.value = TextEditingValue(
      text: codigo,
      selection: TextSelection.collapsed(offset: codigo.length),
    );
  }

  Future<void> _guardarPassword() async {
    if (_aEnviar) return;
    if (!(_formPasswordKey.currentState?.validate() ?? false)) return;

    final token = _token;

    if (token == null) {
      _voltarAoInicio(forcar: true);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _aEnviar = true);

    try {
      await AuthService.redefinirPassword(
        token: token,
        password: _passwordController.text,
      );

      if (!mounted) return;

      HapticFeedback.mediumImpact();

      setState(() {
        _token = null;
        _passo = _Passo.sucesso;
      });
    } on AuthException catch (erro) {
      _mostrarMensagem(erro.mensagem);

      if (mounted && erro.mensagem.contains('expirou')) {
        _voltarAoInicio(forcar: true);
      }
    } catch (_) {
      _mostrarMensagem('Ocorreu um erro. Tenta novamente.');
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
  }

  void _voltarAoInicio({bool forcar = false}) {
    if (_aEnviar && !forcar) return;

    _temporizador?.cancel();
    _codigoController.clear();
    _passwordController.clear();
    _confirmarController.clear();

    setState(() {
      _passo = _Passo.email;
      _token = null;
      _erroCodigo = false;
      _segundosRestantes = 0;
    });
  }

  void _terminar() {
    Navigator.of(context).pop<String>(_emailEnviado);
  }

  // ------------------------------------------------------------------
  // Interface
  // ------------------------------------------------------------------

  int get _indicePasso => switch (_passo) {
        _Passo.email => 0,
        _Passo.codigo => 1,
        _Passo.password => 2,
        _Passo.sucesso => 3,
      };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _passo == _Passo.email || _passo == _Passo.sucesso,
      onPopInvokedWithResult: (didPop, resultado) {
        if (didPop) return;
        _voltarAoInicio();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Recuperar acesso'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_passo != _Passo.sucesso) ...[
                      _Progresso(passoAtual: _indicePasso),
                      const SizedBox(height: 28),
                    ],
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (filho, animacao) {
                          return FadeTransition(
                            opacity: animacao,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.06),
                                end: Offset.zero,
                              ).animate(animacao),
                              child: filho,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey<_Passo>(_passo),
                          child: switch (_passo) {
                            _Passo.email => _passoEmail(context),
                            _Passo.codigo => _passoCodigo(context),
                            _Passo.password => _passoPassword(context),
                            _Passo.sucesso => _passoSucesso(context),
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _passoEmail(BuildContext context) {
    return Form(
      key: _formEmailKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Cabecalho(
            icone: Icons.lock_reset_rounded,
            titulo: 'Esqueceste-te da palavra-passe?',
            subtitulo:
                'Sem stress! Diz-nos o teu email e enviamos-te um código de 6 dígitos para criares uma nova.',
          ),
          const SizedBox(height: 28),
          _Entrada(
            indice: 1,
            child: TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              onFieldSubmitted: (_) => _pedirCodigo(),
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: _validarEmail,
            ),
          ),
          const SizedBox(height: 20),
          _Entrada(
            indice: 2,
            child: _BotaoPrincipal(
              icone: Icons.send_rounded,
              texto: 'Enviar código',
              aEnviar: _aEnviar,
              onPressed: _pedirCodigo,
            ),
          ),
        ],
      ),
    );
  }

  Widget _passoCodigo(BuildContext context) {
    final tema = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Cabecalho(
          icone: Icons.mark_email_unread_outlined,
          titulo: 'Verifica o teu email',
          subtituloRico: TextSpan(
            text: 'Enviámos um código de 6 dígitos para ',
            children: [
              TextSpan(
                text: _emailEnviado,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.asfalto,
                ),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _Entrada(
          indice: 1,
          child: AnimatedBuilder(
            animation: _abanar,
            builder: (context, filho) {
              final deslocamento = math.sin(_abanar.value * math.pi * 6) *
                  12 *
                  (1 - _abanar.value);

              return Transform.translate(
                offset: Offset(deslocamento, 0),
                child: filho,
              );
            },
            child: _CampoCodigo(
              controller: _codigoController,
              focusNode: _codigoFocus,
              erro: _erroCodigo,
              aEnviar: _aEnviar,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _Entrada(
          indice: 2,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _aEnviar ? null : _colarCodigo,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: const Text('Colar código'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _Entrada(
          indice: 3,
          child: _BotaoPrincipal(
            icone: Icons.verified_outlined,
            texto: 'Verificar código',
            aEnviar: _aEnviar,
            ativo: _codigoController.text.length == 6,
            onPressed: _verificarCodigo,
          ),
        ),
        const SizedBox(height: 16),
        _Entrada(
          indice: 4,
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _segundosRestantes > 0
                    ? Text(
                        'Podes pedir um novo código em $_contagemFormatada',
                        key: const ValueKey('contagem'),
                        style: tema.textTheme.bodySmall,
                      )
                    : TextButton(
                        key: const ValueKey('reenviar'),
                        onPressed: _aEnviar
                            ? null
                            : () => _pedirCodigo(reenvio: true),
                        child: const Text('Reenviar código'),
                      ),
              ),
              TextButton(
                onPressed: _aEnviar ? null : _voltarAoInicio,
                child: const Text('Alterar email'),
              ),
              Text(
                'Não o encontras? Vê também a pasta de spam.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _passoPassword(BuildContext context) {
    return Form(
      key: _formPasswordKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Cabecalho(
            icone: Icons.shield_outlined,
            titulo: 'Cria a tua nova palavra-passe',
            subtitulo:
                'Código confirmado! Escolhe uma palavra-passe forte que só tu conheças.',
          ),
          const SizedBox(height: 28),
          _Entrada(
            indice: 1,
            child: TextFormField(
              controller: _passwordController,
              obscureText: _ocultarPassword,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Nova palavra-passe',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _ocultarPassword
                      ? 'Mostrar palavra-passe'
                      : 'Ocultar palavra-passe',
                  onPressed: () {
                    setState(() => _ocultarPassword = !_ocultarPassword);
                  },
                  icon: Icon(
                    _ocultarPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: _validarPassword,
            ),
          ),
          const SizedBox(height: 12),
          _Entrada(
            indice: 2,
            child: _MedidorForca(
              forca: _forcaPassword(_passwordController.text),
              vazia: _passwordController.text.isEmpty,
            ),
          ),
          const SizedBox(height: 16),
          _Entrada(
            indice: 3,
            child: TextFormField(
              controller: _confirmarController,
              obscureText: _ocultarConfirmacao,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _guardarPassword(),
              decoration: InputDecoration(
                labelText: 'Confirmar palavra-passe',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _ocultarConfirmacao
                      ? 'Mostrar confirmação'
                      : 'Ocultar confirmação',
                  onPressed: () {
                    setState(() => _ocultarConfirmacao = !_ocultarConfirmacao);
                  },
                  icon: Icon(
                    _ocultarConfirmacao
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (valor) {
                if (valor == null || valor.isEmpty) {
                  return 'Confirma a tua palavra-passe.';
                }

                if (valor != _passwordController.text) {
                  return 'As palavras-passe não coincidem';
                }

                return null;
              },
            ),
          ),
          const SizedBox(height: 24),
          _Entrada(
            indice: 4,
            child: _BotaoPrincipal(
              icone: Icons.check_rounded,
              texto: 'Guardar palavra-passe',
              aEnviar: _aEnviar,
              onPressed: _guardarPassword,
            ),
          ),
        ],
      ),
    );
  }

  Widget _passoSucesso(BuildContext context) {
    final tema = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        const Center(child: _SucessoAnimado()),
        const SizedBox(height: 32),
        _Entrada(
          indice: 2,
          child: Text(
            'Palavra-passe alterada!',
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 12),
        _Entrada(
          indice: 3,
          child: Text(
            'Já podes iniciar sessão com a tua nova palavra-passe. Enviámos-te também um email de confirmação.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: AppTheme.cinza,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 32),
        _Entrada(
          indice: 4,
          child: FilledButton.icon(
            onPressed: _terminar,
            icon: const Icon(Icons.login),
            label: const Text('Ir para o início de sessão'),
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// Widgets de apoio
// ======================================================================

/// Entrada escalonada: cada elemento sobe e aparece, os últimos um pouco
/// mais devagar, o que cria o efeito de cascata.
class _Entrada extends StatelessWidget {
  final int indice;
  final Widget child;

  const _Entrada({required this.indice, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + indice * 120),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, valor, filho) {
        return Opacity(
          opacity: valor.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: Offset(0, (1 - valor) * 18),
            child: filho,
          ),
        );
      },
    );
  }
}

class _Progresso extends StatelessWidget {
  final int passoAtual;

  const _Progresso({required this.passoAtual});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= passoAtual ? AppTheme.laranja : AppTheme.linha,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Passo ${passoAtual + 1} de 3',
          textAlign: TextAlign.right,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Cabecalho extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String? subtitulo;
  final InlineSpan? subtituloRico;

  const _Cabecalho({
    required this.icone,
    required this.titulo,
    this.subtitulo,
    this.subtituloRico,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final estiloSubtitulo = tema.textTheme.bodyMedium?.copyWith(
      color: AppTheme.cinza,
      height: 1.5,
    );

    return Column(
      children: [
        _IconeCabecalho(icone: icone),
        const SizedBox(height: 24),
        _Entrada(
          indice: 1,
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 10),
        _Entrada(
          indice: 2,
          child: subtituloRico != null
              ? Text.rich(
                  subtituloRico!,
                  textAlign: TextAlign.center,
                  style: estiloSubtitulo,
                )
              : Text(
                  subtitulo ?? '',
                  textAlign: TextAlign.center,
                  style: estiloSubtitulo,
                ),
        ),
      ],
    );
  }
}

/// Ícone com entrada elástica e um anel que "respira".
class _IconeCabecalho extends StatefulWidget {
  final IconData icone;

  const _IconeCabecalho({required this.icone});

  @override
  State<_IconeCabecalho> createState() => _IconeCabecalhoState();
}

class _IconeCabecalhoState extends State<_IconeCabecalho>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulso;

  @override
  void initState() {
    super.initState();
    _pulso = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, escala, filho) {
        return Transform.scale(scale: escala, child: filho);
      },
      child: SizedBox(
        width: 112,
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulso,
              builder: (context, _) {
                final t = Curves.easeInOut.transform(_pulso.value);

                return Transform.scale(
                  scale: 0.9 + 0.1 * t,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.laranja.withValues(alpha: 0.08 + 0.08 * t),
                    ),
                  ),
                );
              },
            ),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.laranja, AppTheme.laranjaPressionado],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.laranja.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(widget.icone, size: 38, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotaoPrincipal extends StatelessWidget {
  final IconData icone;
  final String texto;
  final bool aEnviar;
  final bool ativo;
  final VoidCallback onPressed;

  const _BotaoPrincipal({
    required this.icone,
    required this.texto,
    required this.aEnviar,
    required this.onPressed,
    this.ativo = true,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      // Mantém o botão laranja enquanto envia (os toques são ignorados).
      onPressed: ativo
          ? () {
              if (!aEnviar) onPressed();
            }
          : null,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (filho, animacao) {
          return FadeTransition(
            opacity: animacao,
            child: ScaleTransition(scale: animacao, child: filho),
          );
        },
        child: aEnviar
            ? const SizedBox(
                key: ValueKey('a-enviar'),
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                key: const ValueKey('texto'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icone, size: 20),
                  const SizedBox(width: 10),
                  Text(texto),
                ],
              ),
      ),
    );
  }
}

/// Seis caixas que mostram os dígitos. Um campo invisível recebe a escrita.
class _CampoCodigo extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool erro;
  final bool aEnviar;

  const _CampoCodigo({
    required this.controller,
    required this.focusNode,
    required this.erro,
    required this.aEnviar,
  });

  Future<void> _abrirTeclado() async {
    focusNode.requestFocus();

    try {
      await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } catch (_) {
      // Em plataformas sem teclado virtual não há nada a fazer.
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final largura = math.min(52.0, (limites.maxWidth - 5 * 8) / 6);
        final altura = largura * 1.25;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _abrirTeclado,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ListenableBuilder(
                listenable: Listenable.merge([controller, focusNode]),
                builder: (context, _) {
                  final texto = controller.text;
                  final posicaoAtiva = math.min(texto.length, 5);

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 6; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        _CaixaDigito(
                          largura: largura,
                          altura: altura,
                          digito: i < texto.length ? texto[i] : '',
                          ativa: focusNode.hasFocus && i == posicaoAtiva,
                          erro: erro,
                        ),
                      ],
                    ],
                  );
                },
              ),
              SizedBox(
                width: 1,
                height: 1,
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: true,
                  readOnly: aEnviar,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  showCursor: false,
                  enableInteractiveSelection: false,
                  cursorColor: Colors.transparent,
                  style: const TextStyle(color: Colors.transparent, fontSize: 1),
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CaixaDigito extends StatelessWidget {
  final double largura;
  final double altura;
  final String digito;
  final bool ativa;
  final bool erro;

  const _CaixaDigito({
    required this.largura,
    required this.altura,
    required this.digito,
    required this.ativa,
    required this.erro,
  });

  @override
  Widget build(BuildContext context) {
    final Color corBorda;

    if (erro) {
      corBorda = AppTheme.erro;
    } else if (ativa) {
      corBorda = AppTheme.laranja;
    } else if (digito.isNotEmpty) {
      corBorda = AppTheme.laranja.withValues(alpha: 0.55);
    } else {
      corBorda = AppTheme.linha;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: largura,
      height: altura,
      alignment: Alignment.center,
      transformAlignment: Alignment.center,
      transform: Matrix4.diagonal3Values(
        ativa ? 1.08 : 1.0,
        ativa ? 1.08 : 1.0,
        1.0,
      ),
      decoration: BoxDecoration(
        color: erro ? AppTheme.erro.withValues(alpha: 0.06) : AppTheme.branco,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: corBorda,
          width: ativa || erro ? 2 : 1.5,
        ),
        boxShadow: ativa
            ? [
                BoxShadow(
                  color: AppTheme.laranja.withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : const [],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        transitionBuilder: (filho, animacao) {
          return ScaleTransition(
            scale: animacao,
            child: FadeTransition(opacity: animacao, child: filho),
          );
        },
        child: Text(
          digito,
          key: ValueKey<String>(digito),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: erro ? AppTheme.erro : AppTheme.asfalto,
              ),
        ),
      ),
    );
  }
}

class _MedidorForca extends StatelessWidget {
  final int forca;
  final bool vazia;

  const _MedidorForca({required this.forca, required this.vazia});

  @override
  Widget build(BuildContext context) {
    final Color cor;
    final String rotulo;

    if (vazia) {
      cor = AppTheme.linha;
      rotulo = 'Usa 8+ carateres, maiúsculas, números e símbolos.';
    } else {
      switch (forca) {
        case 0:
        case 1:
          cor = AppTheme.erro;
          rotulo = 'Fraca';
        case 2:
          cor = _amarelo;
          rotulo = 'Razoável';
        case 3:
          cor = AppTheme.laranja;
          rotulo = 'Boa';
        default:
          cor = _verde;
          rotulo = 'Forte';
      }
    }

    final preenchidos = vazia ? 0 : math.max(forca, 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < preenchidos ? cor : AppTheme.linha,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 300),
          style: (Theme.of(context).textTheme.bodySmall ?? const TextStyle())
              .copyWith(color: vazia ? AppTheme.cinza : cor),
          child: Text(rotulo),
        ),
      ],
    );
  }
}

/// Círculo verde que aparece com efeito elástico, ondas a expandir e um
/// visto que se desenha sozinho.
class _SucessoAnimado extends StatelessWidget {
  const _SucessoAnimado();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.linear,
      builder: (context, v, _) {
        final escala = Curves.elasticOut
            .transform(((v / 0.5).clamp(0.0, 1.0)).toDouble());
        final visto = Curves.easeOutCubic
            .transform((((v - 0.4) / 0.5).clamp(0.0, 1.0)).toDouble());

        Widget onda(double atraso) {
          final t = (((v - atraso) / (1 - atraso)).clamp(0.0, 1.0)).toDouble();

          return Transform.scale(
            scale: 1 + 0.9 * t,
            child: Opacity(
              opacity: (0.35 * (1 - t)).clamp(0.0, 1.0).toDouble(),
              child: Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: _verde,
                ),
              ),
            ),
          );
        }

        return SizedBox(
          width: 200,
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              onda(0.25),
              onda(0.5),
              Transform.scale(
                scale: escala,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _verde,
                    boxShadow: [
                      BoxShadow(
                        color: _verde.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _VistoPainter(progresso: visto),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VistoPainter extends CustomPainter {
  final double progresso;

  const _VistoPainter({required this.progresso});

  @override
  void paint(Canvas canvas, Size size) {
    final caminho = Path()
      ..moveTo(size.width * 0.28, size.height * 0.53)
      ..lineTo(size.width * 0.44, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.36);

    final pincel = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metrica in caminho.computeMetrics()) {
      canvas.drawPath(
        metrica.extractPath(0, metrica.length * progresso),
        pincel,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VistoPainter antigo) {
    return antigo.progresso != progresso;
  }
}
