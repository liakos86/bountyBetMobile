import 'package:flutter/material.dart';
import 'package:flutter_app/l10n/app_localizations.dart';
import 'package:flutter_app/widgets/DialogRegister.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helper/SharedPrefs.dart';
import '../models/User.dart';
import '../models/constants/Constants.dart';
import 'ForgotPassPage.dart';

class RegisterPage extends StatelessWidget {
  final Function callback;

  const RegisterPage({super.key, required this.callback});

  Future<void> updatePrefsMongoUserId(User user) async {
    final SharedPreferences shprefs = await SharedPreferences.getInstance();
    if (user.mongoUserId != Constants.defMongoId) {
      shprefs.setString(Constants.mongoId, user.mongoUserId);
      if (user.fantasyLeagueMongoId != null) {
        shprefs.setString(sp_fantasy_league_id, user.fantasyLeagueMongoId??'');
      }
    }else{
      shprefs.remove(Constants.mongoId);
      shprefs.remove(sp_fantasy_league_id);
    }
  }


  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(l10n.register),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: DialogRegister(callback: callback)),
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