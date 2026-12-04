import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_screen.dart';
import 'login_screen.dart';
import 'player_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //Players and stats are stored on this device for now. To use cloud accounts,
  //pass a different PlayerRepository here.
  final prefs = await SharedPreferences.getInstance();
  await PlayerSession.init(LocalPlayerRepository(prefs));

  runApp(const GSolitaireApp());
}

class GSolitaireApp extends StatelessWidget {
  const GSolitaireApp({super.key});

  // ignore: constant_identifier_names
  static const APP_VERSION = '2.0';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GSolitaire',
      theme: ThemeData(
        // colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      //Skip the login screen if a player was signed in last time
      home: PlayerSession.currentPlayer.value == null
          ? const LoginScreen()
          : const GameScreen(), //8*10^67
    );
  }
}
