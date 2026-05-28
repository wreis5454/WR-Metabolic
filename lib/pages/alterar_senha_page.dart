import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/services/auth_service.dart';
import '../core/utils/form_validators.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/async_action_button.dart';
import '../core/widgets/auth_page_scaffold.dart';

class AlterarSenhaPage extends StatefulWidget {
  final String email;
  final bool recuperacao;

  const AlterarSenhaPage({
    super.key,
    required this.email,
    this.recuperacao = false,
  });

  @override
  State<AlterarSenhaPage> createState() => _AlterarSenhaPageState();
}

class _AlterarSenhaPageState extends State<AlterarSenhaPage> {
  final novaSenhaCtrl = TextEditingController();
  final confirmarSenhaCtrl = TextEditingController();
  final codigoCtrl = TextEditingController();

  bool loading = false;
  late final AuthService _authService;

  bool get _modoRecuperacao => widget.recuperacao;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
  }

  Future<void> _solicitarConfirmacao() async {
    if (loading || _modoRecuperacao) return;

    final senha = novaSenhaCtrl.text.trim();
    final passwordError = FormValidators.validatePasswordConfirmation(
      senha,
      confirmarSenhaCtrl.text,
    );
    if (passwordError != null) {
      _mostrarMensagem(passwordError);
      return;
    }

    setState(() => loading = true);

    final token = await _authService.solicitarAlteracaoSenha(
      email: widget.email,
      novaSenha: senha,
    );

    if (!mounted) return;
    setState(() => loading = false);

    if (token == null) {
      _mostrarMensagem('Nao foi possivel enviar a confirmacao');
      return;
    }

    _mostrarMensagem('Codigo enviado para o email informado');
  }

  Future<void> _confirmarAlteracao() async {
    if (loading) return;

    final codigo = codigoCtrl.text.trim();
    final senha = novaSenhaCtrl.text.trim();
    final codeError = FormValidators.validateSixDigitCode(codigo);
    final passwordError = FormValidators.validatePasswordConfirmation(
      senha,
      confirmarSenhaCtrl.text,
    );

    if (codeError != null || passwordError != null) {
      _mostrarMensagem(codeError ?? passwordError!);
      return;
    }

    setState(() => loading = true);

    final ok = _modoRecuperacao
        ? await _authService.confirmarAlteracaoSenha(
            email: widget.email,
            token: codigo,
            novaSenha: senha,
          )
        : await _authService.confirmarAlteracaoSenha(
            email: widget.email,
            token: codigo,
          );

    if (!mounted) return;
    setState(() => loading = false);

    if (ok) {
      _mostrarMensagem('Senha alterada com sucesso');
      final navigator = Navigator.of(context);
      navigator.pop();
      if (_modoRecuperacao && navigator.canPop()) {
        navigator.pop();
      }
    } else {
      _mostrarMensagem('Codigo invalido ou expirado');
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  @override
  void dispose() {
    novaSenhaCtrl.dispose();
    confirmarSenhaCtrl.dispose();
    codigoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modoRecuperacao = _modoRecuperacao;
    final passwordFields = [
      AppTextField(
        controller: novaSenhaCtrl,
        obscureText: true,
        textInputAction: TextInputAction.next,
        label: 'Nova senha',
        icon: Icons.lock_outline,
      ),
      const SizedBox(height: 14),
      AppTextField(
        controller: confirmarSenhaCtrl,
        obscureText: true,
        textInputAction: TextInputAction.next,
        label: 'Confirmar nova senha',
        icon: Icons.verified_user_outlined,
      ),
    ];

    return AuthPageScaffold(
      title: modoRecuperacao ? 'Redefinir senha' : 'Confirme pelo email',
      subtitle: modoRecuperacao
          ? 'Digite o codigo de 6 digitos enviado para ${widget.email} e defina sua nova senha.'
          : 'Enviaremos um codigo para ${widget.email}.',
      children: [
        if (!modoRecuperacao) ...[
          ...passwordFields,
          const SizedBox(height: 12),
          AsyncActionButton(
            loading: loading,
            onPressed: loading ? null : _solicitarConfirmacao,
            label: 'Enviar confirmacao',
            icon: Icons.mark_email_read_outlined,
            outlined: true,
          ),
          const SizedBox(height: 24),
        ] else ...[
          ...passwordFields,
          const SizedBox(height: 14),
        ],
        AppTextField(
          controller: codigoCtrl,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onSubmitted: (_) => _confirmarAlteracao(),
          label: 'Codigo recebido',
          hintText: '6 digitos',
          icon: Icons.pin_outlined,
        ),
        const SizedBox(height: 20),
        AsyncActionButton(
          loading: loading,
          onPressed: loading ? null : _confirmarAlteracao,
          label: modoRecuperacao ? 'Redefinir senha' : 'Confirmar alteracao',
          icon: Icons.check_circle_outline,
        ),
      ],
    );
  }
}
