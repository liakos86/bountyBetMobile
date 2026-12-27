import 'package:flutter/material.dart';
import 'package:flutter_app/l10n/app_localizations.dart';
import 'package:flutter_app/widgets/DialogLogin.dart';

import 'ForgotPassPage.dart';

class LoginPage extends StatelessWidget {
  final Function callback;

  const LoginPage({super.key, required this.callback});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(l10n.login),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: DialogLogin(callback: callback)),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ForgotPassPage()),
              ),
              child: Text(l10n.forgot_pass),
            ),
          ],
        ),
      ),
    );
  }
}