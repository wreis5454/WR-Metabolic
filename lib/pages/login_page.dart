import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/services/navigation_service.dart';
import '../core/utils/form_validators.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/async_action_button.dart';
import '../core/widgets/auth_page_scaffold.dart';
import 'cadastro_page.dart';
import 'home_page.dart';
import 'recuperar_senha_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailCtrl = TextEditingController();
  final senhaCtrl = TextEditingController();
  bool _senhaVisivel = false;

  @override
  void dispose() {
    emailCtrl.dispose();
    senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final auth = context.read<AuthProvider>();
    if (auth.loading) return;

    final emailError = FormValidators.validateEmail(emailCtrl.text);
    if (emailError != null) {
      _mostrarMensagem(emailError);
      return;
    }

    final passwordError = FormValidators.validatePassword(senhaCtrl.text);
    if (passwordError != null) {
      _mostrarMensagem(passwordError);
      return;
    }

    final success = await auth.login(
      email: emailCtrl.text,
      password: senhaCtrl.text,
    );

    if (!mounted) return;

    if (success) {
      NavigationService.replaceWith(context, const HomePage());
    } else if (auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage!)),
      );
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthPageScaffold(
      logoWidth: 190,
      logoHeight: 150,
      title: 'Entrar',
      subtitle: 'Acesse sua conta com email e senha.',
      children: [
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
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _entrar(),
          label: 'Senha',
          icon: Icons.password,
          suffixIcon: IconButton(
            icon: Icon(
              _senhaVisivel ? Icons.visibility_off : Icons.visibility,
            ),
            onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
          ),
        ),
        const SizedBox(height: 18),
        AsyncActionButton(
          loading: auth.loading,
          onPressed: auth.loading ? null : _entrar,
          label: 'Entrar',
          icon: Icons.login,
        ),
        TextButton(
          onPressed: auth.loading
              ? null
              : () {
                  NavigationService.openPage(
                      context, const RecuperarSenhaPage());
                },
          child: const Text('Esqueci minha senha'),
        ),
        const SizedBox(height: 8),
        AsyncActionButton(
          loading: auth.loading,
          onPressed: auth.loading
              ? null
              : () {
                  NavigationService.openPage(context, const CadastroPage());
                },
          label: 'Criar conta',
          icon: Icons.person_add_alt_1,
          outlined: true,
        ),
      ],
    );
  }
}
