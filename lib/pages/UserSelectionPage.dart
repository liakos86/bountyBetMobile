import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/helper/SharedPrefs.dart';
import 'package:flutter_app/l10n/app_localizations.dart';
import 'package:flutter_app/models/User.dart';
import 'package:flutter_app/models/constants/Constants.dart';
import 'package:flutter_app/models/context/AppContext.dart';
import 'package:flutter_app/pages/LoginPage.dart';
import 'package:flutter_app/pages/ParentPage.dart';
import 'package:flutter_app/pages/RegisterPage.dart';
import 'package:flutter_app/utils/client/HttpActionsClient.dart';
import 'package:flutter_app/widgets/DialogUserRegistered.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ParentPage tab indexes
const int _kTabFantasy = 0;
const int _kTabMatches = 1;
const int _kTabLive = 2;
const int _kTabLeaders = 3;

class UserSelectionPage extends StatefulWidget {
  const UserSelectionPage({super.key});

  @override
  State<UserSelectionPage> createState() => _UserSelectionPageState();
}

class _UserSelectionPageState extends State<UserSelectionPage> {
  static final Color _background = Colors.blue.shade700;

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  /// Replaces everything on the stack with a fresh ParentPage.
  void _openParentPage(int tabIndex) {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => ParentPage(tabIndex)),
          (_) => false,
    );
  }

  // ---------------------------------------------------------------------------
  // Register / login callbacks (logic copied from ParentPageState)
  // ---------------------------------------------------------------------------

  Future<void> _registerUserCallback(User user) async {
    // Registration failed: show the error and stay on the register page.
    if (user.errorMessage != Constants.empty) {
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => DialogUserRegistered(text: user.errorMessage),
      );
      return;
    }

    await _updatePrefsMongoUserId(user);
    AppContext.user.deepCopyFrom(user);

    if (!mounted) return;

    _checkFirebasePermission();

    final String content =
        AppLocalizations.of(context)!.email_verification + user.email;

    await showDialog(
      context: context,
      builder: (_) => DialogUserRegistered(text: content),
    );

    _openParentPage(_kTabFantasy);
  }

  Future<void> _loginUserCallback(User user) async {
    // Login failed: show the error and stay on the login page.
    if (user.errorMessage != Constants.empty) {
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppLocalizations.of(ctx)!.login_error),
          content: DialogUserRegistered(text: user.errorMessage),
          elevation: 20,
        ),
      );
      return;
    }

    await _updatePrefsMongoUserId(user);
    AppContext.user.deepCopyFrom(user);
    await _loadFantasyLeague(user);

    _openParentPage(_kTabFantasy);
  }

  Future<void> _updatePrefsMongoUserId(User user) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (user.mongoUserId != Constants.defMongoId) {
      await prefs.setString(Constants.mongoId, user.mongoUserId);
      if (user.fantasyLeagueMongoId != null) {
        await prefs.setString(
            sp_fantasy_league_id, user.fantasyLeagueMongoId ?? '');
      }
    } else {
      await prefs.remove(Constants.mongoId);
      await prefs.remove(sp_fantasy_league_id);
    }
  }

  Future<void> _loadFantasyLeague(User user) async {
    if (Constants.defMongoId == user.mongoUserId ||
        user.fantasyLeagueMongoId == null) {
      return;
    }

    final leagues =
    await HttpActionsClient.getFantasyLeaguesAsync(user.mongoUserId);
    final incoming = leagues.firstWhereOrNull(
            (element) => element.mongoId == user.fantasyLeagueMongoId);
    if (incoming == null) return;

    AppContext.fantasyLeague.copyFrom(incoming);
  }

  Future<NotificationSettings> _checkFirebasePermission() async {
    return await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final items = <_TileItem>[
      _TileItem(
        title: 'Register',
        subtitle: 'Create a new account',
        icon: Icons.person_add_alt_1,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => RegisterPage(callback: _registerUserCallback),
        )),
      ),
      _TileItem(
        title: 'Login',
        subtitle: 'I already have an account',
        icon: Icons.login,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => LoginPage(callback: _loginUserCallback),
        )),
      ),
      _TileItem(
        title: 'Matches',
        subtitle: 'Fixtures and results',
        icon: Icons.sports_soccer,
        onTap: () => _openParentPage(_kTabMatches),
      ),
      _TileItem(
        title: 'Live',
        subtitle: 'Games in progress',
        icon: Icons.live_tv,
        onTap: () => _openParentPage(_kTabLive),
      ),
      _TileItem(
        title: 'Leaderboard',
        subtitle: 'See who is on top',
        icon: Icons.emoji_events,
        onTap: () => _openParentPage(_kTabLeaders),
      ),
    ];

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Welcome'),
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Static soccer-ball pattern behind the tiles
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SoccerPatternPainter(
                  color: Colors.white.withOpacity(0.12),
                ),
              ),
            ),
          ),
          SafeArea(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) => _SelectionCard(item: items[i]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints a staggered, slightly rotated grid of soccer-ball icons.
class _SoccerPatternPainter extends CustomPainter {
  final Color color;
  final double iconSize;
  final double spacing;

  const _SoccerPatternPainter({
    required this.color,
    this.iconSize = 34,
    this.spacing = 64,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const icon = Icons.sports_soccer;
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: iconSize,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    int row = 0;
    for (double y = 0; y < size.height + spacing; y += spacing, row++) {
      // Offset every other row by half a step for a staggered look
      final xOffset = row.isOdd ? spacing / 2 : 0.0;
      int col = 0;
      for (double x = -spacing / 2;
      x < size.width + spacing;
      x += spacing, col++) {
        final cx = x + xOffset + painter.width / 2;
        final cy = y + painter.height / 2;
        canvas.save();
        canvas.translate(cx, cy);
        // Deterministic small tilt so the pattern feels less rigid
        canvas.rotate(((row * 3 + col * 5) % 7 - 3) * 0.12 * math.pi / 3);
        painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SoccerPatternPainter old) =>
      old.color != color || old.iconSize != iconSize || old.spacing != spacing;
}

class _TileItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _TileItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

class _SelectionCard extends StatelessWidget {
  final _TileItem item;

  const _SelectionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black45,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.blue.shade50,
                child: Icon(item.icon, size: 28, color: Colors.blue.shade800),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                style: textTheme.titleMedium?.copyWith(color: Colors.black87),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                item.subtitle,
                style: textTheme.bodySmall?.copyWith(color: Colors.black54),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}



// import 'dart:math' as math;
//
// import 'package:flutter/material.dart';
//
// import '../models/User.dart';
// import 'LoginPage.dart';
// import 'ParentPage.dart';
// import 'RegisterPage.dart';
//
// // TODO: replace these with your real page imports
// // import 'matches_page.dart';
// // import 'live_page.dart';
// // import 'leaderboard_page.dart';
//
// class UserSelectionPage extends StatelessWidget {
//   final Function registerCallback;
//   final Function loginCallback;
//
//   const UserSelectionPage({
//   super.key,
//   required this.registerCallback,
//   required this.loginCallback,
//   });
//
//   static final Color _background = Colors.blue.shade700;
//
//
//
//   @override
//   Widget build(BuildContext context) {
//     // TODO: point each builder at your real page widget
//     final items = <_TileItem>[
//       _TileItem(
//         title: 'Register',
//         subtitle: 'Create a new account',
//         icon: Icons.person_add_alt_1,
//         builder: (_) => RegisterPage(callback: registerCallback),
//       ),
//       _TileItem(
//         title: 'Login',
//         subtitle: 'I already have an account',
//         icon: Icons.login,
//         builder: (_) => LoginPage(callback: loginCallback),
//       ),
//       _TileItem(
//         title: 'Matches',
//         subtitle: 'Fixtures and results',
//         icon: Icons.sports_soccer,
//         builder: (_) => ParentPage(1)
//       ),
//       _TileItem(
//         title: 'Live',
//         subtitle: 'Games in progress',
//         icon: Icons.live_tv,
//         builder: (_) =>  ParentPage(2)
//       ),
//       _TileItem(
//         title: 'Leaderboard',
//         subtitle: 'See who is on top',
//         icon: Icons.emoji_events,
//         builder: (_) =>  ParentPage(3)
//       ),
//     ];
//
//     return Scaffold(
//       backgroundColor: _background,
//       appBar: AppBar(
//         title: const Text('Welcome'),
//         backgroundColor: _background,
//         foregroundColor: Colors.white,
//         elevation: 0,
//         scrolledUnderElevation: 0,
//       ),
//       body: Stack(
//         children: [
//           // Static soccer-ball pattern behind the tiles
//           Positioned.fill(
//             child: RepaintBoundary(
//               child: CustomPaint(
//                 painter: _SoccerPatternPainter(
//                   color: Colors.white.withOpacity(0.12),
//                 ),
//               ),
//             ),
//           ),
//           SafeArea(
//             child: GridView.builder(
//               padding: const EdgeInsets.all(16),
//               gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                 crossAxisCount: 2,
//                 crossAxisSpacing: 12,
//                 mainAxisSpacing: 12,
//                 childAspectRatio: 0.95,
//               ),
//               itemCount: items.length,
//               itemBuilder: (context, i) => _SelectionCard(item: items[i]),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// /// Paints a staggered, slightly rotated grid of soccer-ball icons.
// class _SoccerPatternPainter extends CustomPainter {
//   final Color color;
//   final double iconSize;
//   final double spacing;
//
//   const _SoccerPatternPainter({
//     required this.color,
//     this.iconSize = 34,
//     this.spacing = 64,
//   });
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     const icon = Icons.sports_soccer;
//     final painter = TextPainter(
//       text: TextSpan(
//         text: String.fromCharCode(icon.codePoint),
//         style: TextStyle(
//           fontSize: iconSize,
//           fontFamily: icon.fontFamily,
//           package: icon.fontPackage,
//           color: color,
//         ),
//       ),
//       textDirection: TextDirection.ltr,
//     )..layout();
//
//     int row = 0;
//     for (double y = 0; y < size.height + spacing; y += spacing, row++) {
//       // Offset every other row by half a step for a staggered look
//       final xOffset = row.isOdd ? spacing / 2 : 0.0;
//       int col = 0;
//       for (double x = -spacing / 2; x < size.width + spacing; x += spacing, col++) {
//         final cx = x + xOffset + painter.width / 2;
//         final cy = y + painter.height / 2;
//         canvas.save();
//         canvas.translate(cx, cy);
//         // Deterministic small tilt so the pattern feels less rigid
//         canvas.rotate(((row * 3 + col * 5) % 7 - 3) * 0.12 * math.pi / 3);
//         painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
//         canvas.restore();
//       }
//     }
//   }
//
//   @override
//   bool shouldRepaint(covariant _SoccerPatternPainter old) =>
//       old.color != color || old.iconSize != iconSize || old.spacing != spacing;
// }
//
// class _TileItem {
//   final String title;
//   final String subtitle;
//   final IconData icon;
//   final WidgetBuilder builder;
//
//   const _TileItem({
//     required this.title,
//     required this.subtitle,
//     required this.icon,
//     required this.builder,
//   });
// }
//
// class _SelectionCard extends StatelessWidget {
//   final _TileItem item;
//
//   const _SelectionCard({required this.item});
//
//   @override
//   Widget build(BuildContext context) {
//     final textTheme = Theme.of(context).textTheme;
//
//     return Card(
//       color: Colors.white,
//       elevation: 4,
//       shadowColor: Colors.black45,
//       clipBehavior: Clip.antiAlias,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: InkWell(
//         onTap: () => Navigator.of(context).push(
//           MaterialPageRoute(builder: item.builder),
//         ),
//         child: Padding(
//           padding: const EdgeInsets.all(12),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               CircleAvatar(
//                 radius: 28,
//                 backgroundColor: Colors.blue.shade50,
//                 child: Icon(item.icon, size: 28, color: Colors.blue.shade800),
//               ),
//               const SizedBox(height: 12),
//               Text(
//                 item.title,
//                 style: textTheme.titleMedium?.copyWith(color: Colors.black87),
//                 textAlign: TextAlign.center,
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//               ),
//               const SizedBox(height: 4),
//               Text(
//                 item.subtitle,
//                 style: textTheme.bodySmall?.copyWith(color: Colors.black54),
//                 textAlign: TextAlign.center,
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
// }