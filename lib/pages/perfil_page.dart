import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/services/navigation_service.dart';
import '../core/widgets/brand_logo.dart';
import '../core/widgets/brand_scaffold.dart';
import '../providers/theme_provider.dart';
import 'login_page.dart';
import 'alterar_senha_page.dart';

class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return BrandScaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const BrandLogo(width: 150, height: 112),
            const SizedBox(height: 20),
            const Text(
              'Usuario',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(auth.email, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 30),
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock),
                title: const Text('Alterar senha'),
                onTap: () {
                  NavigationService.openPage(
                    context,
                    AlterarSenhaPage(email: auth.email),
                  );
                },
              ),
            ),
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.dark_mode),
                    title: const Text('Tema escuro'),
                    value: themeProvider.isDarkMode,
                    onChanged: (value) {
                      themeProvider.toggleTheme(value);
                    },
                  ),
                );
              },
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sair'),
                onTap: () async {
                  await auth.logout();
                  if (!context.mounted) return;
                  NavigationService.replaceAllWith(context, const LoginPage());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
