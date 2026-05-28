import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/services/navigation_service.dart';
import '../core/utils/form_validators.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/async_action_button.dart';
import '../core/widgets/auth_page_scaffold.dart';
import 'home_page.dart';

class CadastroPage extends StatefulWidget {
  const CadastroPage({super.key});

  @override
  State<CadastroPage> createState() => _CadastroPageState();
}

class _CadastroPageState extends State<CadastroPage> {
  final nomeCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final senhaCtrl = TextEditingController();
  final confirmarSenhaCtrl = TextEditingController();
  bool _senhaVisivel = false;
  bool _confirmarSenhaVisivel = false;

  @override
  void dispose() {
    nomeCtrl.dispose();
    emailCtrl.dispose();
    senhaCtrl.dispose();
    confirmarSenhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    final auth = context.read<AuthProvider>();
    if (auth.loading) return;

    final nameError = FormValidators.validateName(nomeCtrl.text);
    if (nameError != null) {
      _mostrarMensagem(nameError);
      return;
    }

    final emailError = FormValidators.validateEmail(emailCtrl.text);
    if (emailError != null) {
      _mostrarMensagem(emailError);
      return;
    }

    final senhaTexto = senhaCtrl.text.trim();
    final passwordError = FormValidators.validatePasswordConfirmation(
      senhaTexto,
      confirmarSenhaCtrl.text,
    );
    if (passwordError != null) {
      _mostrarMensagem(passwordError);
      return;
    }

    final success = await auth.register(
      name: nomeCtrl.text,
      email: emailCtrl.text,
      password: senhaTexto,
    );

    if (!mounted) return;

    if (success) {
      NavigationService.replaceAllWith(context, const HomePage());
    } else if (auth.errorMessage != null) {
      _mostrarMensagem(auth.errorMessage!);
    } else {
      _mostrarMensagem('Nao foi possivel criar a conta agora');
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  Widget _senhaSuffixIcon(bool visivel, VoidCallback toggle) {
    return IconButton(
      icon: Icon(visivel ? Icons.visibility_off : Icons.visibility),
      onPressed: toggle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthPageScaffold(
      title: 'Crie sua conta',
      subtitle: 'Crie sua conta com email e senha para usar a API em PHP.',
      children: [
        AppTextField(
          controller: nomeCtrl,
          textInputAction: TextInputAction.next,
          label: 'Nome',
          icon: Icons.person_outline,
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          label: 'Email',
          icon: Icons.email_outlined,
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: senhaCtrl,
          obscureText: !_senhaVisivel,
          textInputAction: TextInputAction.next,
          label: 'Senha',
          icon: Icons.lock_outline,
          suffixIcon: _senhaSuffixIcon(
            _senhaVisivel,
            () => setState(() => _senhaVisivel = !_senhaVisivel),
          ),
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: confirmarSenhaCtrl,
          obscureText: !_confirmarSenhaVisivel,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _cadastrar(),
          label: 'Confirmar senha',
          icon: Icons.verified_user_outlined,
          suffixIcon: _senhaSuffixIcon(
            _confirmarSenhaVisivel,
            () => setState(
              () => _confirmarSenhaVisivel = !_confirmarSenhaVisivel,
            ),
          ),
        ),
        const SizedBox(height: 20),
        AsyncActionButton(
          loading: auth.loading,
          onPressed: auth.loading ? null : _cadastrar,
          label: 'Cadastrar',
          icon: Icons.person_add_alt_1,
        ),
      ],
    );
  }
}
