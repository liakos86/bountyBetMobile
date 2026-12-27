import 'package:flutter/material.dart';
import 'package:flutter_app/l10n/app_localizations.dart';
import 'package:flutter_app/widgets/DialogForgotPass.dart';

class ForgotPassPage extends StatelessWidget {
  const ForgotPassPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.forgot_pass),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: const SafeArea(child: DialogForgotPass()),
    );
  }
}