import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/services/navigation_service.dart';
import '../core/utils/form_validators.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/async_action_button.dart';
import '../core/widgets/auth_page_scaffold.dart';
import 'alterar_senha_page.dart';

class RecuperarSenhaPage extends StatefulWidget {
  final String? email;

  const RecuperarSenhaPage({super.key, this.email});

  @override
  State<RecuperarSenhaPage> createState() => _RecuperarSenhaPageState();
}

class _RecuperarSenhaPageState extends State<RecuperarSenhaPage> {
  final emailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    emailCtrl.text = widget.email?.trim() ?? '';
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviarCodigo() async {
    final auth = context.read<AuthProvider>();
    if (auth.loading) return;

    final email = emailCtrl.text.trim();
    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) {
      _mostrarMensagem(emailError);
      return;
    }

    await auth.resetPassword(email: email);

    if (!mounted) return;

    if (auth.errorMessage != null) {
      _mostrarMensagem(auth.errorMessage!);
    } else {
      _mostrarMensagem('Codigo enviado para o email informado');
      if (!mounted) return;
      NavigationService.openPage(
        context,
        AlterarSenhaPage(
          email: email,
          recuperacao: true,
        ),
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
      title: 'Recuperar senha',
      subtitle: 'Enviaremos um email para redefinir sua senha.',
      children: [
        AppTextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          label: 'Email cadastrado',
          icon: Icons.email_outlined,
        ),
        const SizedBox(height: 12),
        AsyncActionButton(
          loading: auth.loading,
          onPressed: auth.loading ? null : _enviarCodigo,
          label: 'Enviar codigo',
          icon: Icons.mark_email_read_outlined,
          outlined: true,
        ),
      ],
    );
  }
}
