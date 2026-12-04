import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:gsolitaire/deals_52.dart';
import 'package:gsolitaire/deals_calculator.dart';
import 'package:gsolitaire/game_screen.dart';
import 'package:gsolitaire/login_screen.dart';
import 'package:gsolitaire/player_session.dart';
import 'package:gsolitaire/main.dart';
import 'package:gsolitaire/playing_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings extends StatefulWidget {
  static String COLOR_AREA_APP_BACKGROUND = 'App Background';
  static String COLOR_AREA_APP_FOREGROUND = 'App Foreground';
  static String COLOR_AREA_APP_BAR = 'App Bar';
  static String COLOR_AREA_BOTTOM_NAV = 'Bottom Nav';
  static String COLOR_AREA_CARD_BACK = 'Card Back';
  static String COLOR_AREA_CARD_FRONT = 'Card Front';

  static ValueNotifier<Map<String, Color>> colorMapNotifier = ValueNotifier({
    COLOR_AREA_APP_BACKGROUND: Colors.white10,
    COLOR_AREA_APP_FOREGROUND: Colors.white,
    COLOR_AREA_APP_BAR: Colors.white12,
    COLOR_AREA_BOTTOM_NAV: Colors.white12,
    COLOR_AREA_CARD_BACK: Colors.grey[600]!,
    COLOR_AREA_CARD_FRONT: Colors.grey[350]!,
  });

  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  late final futurePrefs;
  String? selectedAreaForSettingColor;

  @override
  initState() {
    // print('Settings initState()');
    super.initState();
    futurePrefs = SharedPreferences.getInstance().then((prefs) {
      if (GameScreen.weatherKeyController.text.isEmpty) {
        GameScreen.weatherKeyController.text =
            prefs.getString('weatherKey') ?? '';
        // print('weatherKey: ${GameScreen.weatherKeyController.text}');
      }
      if (GameScreen.latitudeController.text.isEmpty) {
        GameScreen.latitudeController.text = prefs.getString('lat') ?? '';
        // print('lat: ${GameScreen.latitudeController.text}');
      }
      if (GameScreen.longitudeController.text.isEmpty) {
        GameScreen.longitudeController.text = prefs.getString('long') ?? '';
        // print('long: ${GameScreen.longitudeController.text}');
      }
      return prefs;
    });
  }

  @override
  Widget build(BuildContext context) {
    TextEditingController tmpController = TextEditingController();
    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            Settings.colorMapNotifier.value[Settings.COLOR_AREA_APP_BAR],
        foregroundColor:
            Settings.colorMapNotifier.value[Settings.COLOR_AREA_APP_FOREGROUND],
        title: const Text('Settings'),
      ),
      backgroundColor:
          Settings.colorMapNotifier.value[Settings.COLOR_AREA_APP_BACKGROUND],
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/52!-logo.png',
                      width: 50, height: 50),
                  const SizedBox(width: 8),
                  Text('Solitaire version: ${GSolitaireApp.APP_VERSION}',
                      style: TextStyle(
                          fontSize: 24,
                          color: Settings.colorMapNotifier
                              .value[Settings.COLOR_AREA_APP_FOREGROUND])),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FutureBuilder(
              future: futurePrefs,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  return _buildSettings(context, snapshot.data);
                } else {
                  return const CircularProgressIndicator();
                }
              },
            ),
            const SizedBox(height: 20),
            Text('Current screen dimensions',
                style: TextStyle(
                    color: Settings.colorMapNotifier
                        .value[Settings.COLOR_AREA_APP_FOREGROUND])),
            Text(
                '${MediaQuery.of(context).size.width.toStringAsFixed(0)} x ${MediaQuery.of(context).size.height.toStringAsFixed(0)}',
                style: TextStyle(
                    color: Settings.colorMapNotifier
                        .value[Settings.COLOR_AREA_APP_FOREGROUND])),

            //Add field for weather API key that is saved in shared preferences
            const SizedBox(height: 20),
            Text('Weather API Key',
                style: TextStyle(
                    color: Settings.colorMapNotifier
                        .value[Settings.COLOR_AREA_APP_FOREGROUND])),

            //Weather key
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                    width: 250,
                    child: TextField(
                      controller: GameScreen.weatherKeyController,
                      decoration: const InputDecoration(
                        hintText: 'API key',
                        fillColor: Colors.white,
                        filled: true,
                      ),
                    )),
                const SizedBox(width: 10),
                ElevatedButton(
                    onPressed: () async {
                      var prefs = await SharedPreferences.getInstance();
                      prefs.setString(
                          'weatherKey', GameScreen.weatherKeyController.text);
                      await showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text('API Key Saved'),
                              content:
                                  const Text('The API key has been saved.'),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                  child: const Text('OK'),
                                ),
                              ],
                            );
                          });
                    },
                    child: const Text('Save')),
              ],
            ),

            const SizedBox(height: 10),
            Text('Location',
                style: TextStyle(
                    color: Settings.colorMapNotifier
                        .value[Settings.COLOR_AREA_APP_FOREGROUND])),
            //Location text boxes
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                    width: 70,
                    child: TextField(
                      controller: GameScreen.latitudeController,
                      decoration: const InputDecoration(
                        hintText: 'Latitude',
                        fillColor: Colors.white,
                        filled: true,
                      ),
                    )),
                const SizedBox(width: 10),
                SizedBox(
                    width: 70,
                    child: TextField(
                      controller: GameScreen.longitudeController,
                      decoration: const InputDecoration(
                        hintText: 'Longitude',
                        fillColor: Colors.white,
                        filled: true,
                      ),
                    )),
                const SizedBox(width: 10),
                ElevatedButton(
                    onPressed: () async {
                      var prefs = await SharedPreferences.getInstance();
                      prefs.setString(
                          'lat', GameScreen.latitudeController.text);
                      prefs.setString(
                          'long', GameScreen.longitudeController.text);
                      await showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text('Location Saved'),
                              content:
                                  const Text('The location has been saved.'),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                  child: const Text('OK'),
                                ),
                              ],
                            );
                          });
                    },
                    child: const Text('Save')),
              ],
            ),
            const SizedBox(height: 10),
            SelectableText(GameScreen.savedDeck.map((card) => '${card.value}${card.suit}').join(',')),
            //Add a textfield and a button. When the button is pressed take the textfield contents and write to savedGame and then call replay game using savedGame.
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 150,
                  child: TextField(controller: tmpController)
                ),
                ElevatedButton(onPressed: () {
                  //Parse string of values and suits into savedGame list
                  List<String> cardStrings = tmpController.text.split(',');
                  GameScreen.savedDeck.clear();
                  for(String cardString in cardStrings) {
                    //Split cardString in value and suit
                    String value = cardString.substring(0, cardString.length - 1);
                    String suit = cardString.substring(cardString.length - 1);
                    GameScreen.savedDeck.add(PlayingCard(value, suit, false));
                  }

                }, child: const Text('Save this game'))
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changePassword(BuildContext context) async {
    final player = PlayerSession.currentPlayer.value;
    if (player == null) return;

    //Players created before v2.0 may not have a password to check yet
    if (await PlayerSession.repository.hasPassword(player)) {
      if (!context.mounted) return;
      final current = await showDialog<String>(
        context: context,
        builder: (context) => PasswordDialog(
          title: 'Current password',
          validate: (password) async =>
              await PlayerSession.repository.checkPassword(player, password)
                  ? null
                  : 'Wrong password',
        ),
      );
      if (current == null) return;
    }

    if (!context.mounted) return;
    final newPassword = await showDialog<String>(
      context: context,
      builder: (context) =>
          const PasswordDialog(title: 'New password', confirm: true),
    );
    if (newPassword == null) return;
    await PlayerSession.repository.setPassword(player, newPassword);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed')));
  }

  static String _winRate(PlayerStats stats) => stats.gamesPlayed == 0
      ? '-'
      : '${(100 * stats.gamesWon / stats.gamesPlayed).toStringAsFixed(1)}%';

  /// How much of the 52! possible deals have been played.
  Widget _buildDealsProgress(Color? foreground) {
    return FutureBuilder<List<PlayerStats>>(
      future: Future.wait(
          [PlayerSession.stats(), PlayerSession.allPlayersStats()]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CircularProgressIndicator();
        final mine = snapshot.data![0];
        final everyone = snapshot.data![1];
        final myPercent = Deals52.percentText(mine.gamesPlayed);

        final heading = TextStyle(fontSize: 20, color: foreground);
        final body = TextStyle(fontSize: 14, color: foreground);
        final small = TextStyle(
            fontSize: 11, fontStyle: FontStyle.italic, color: foreground);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Text('52! Progress', style: heading),
              const SizedBox(height: 6),
              Text('Possible deals: 52! ≈ ${Deals52.totalDealsText()}',
                  style: body, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                  'You: ${mine.gamesPlayed} games, ${_winRate(mine)} won\n'
                  'Share of all deals: ${Deals52.fractionText(mine.gamesPlayed)}',
                  style: body,
                  textAlign: TextAlign.center),
              if (myPercent != null)
                Text(
                    "That's ${myPercent.percent}, "
                    'with ${myPercent.zeros} zeros after the decimal point.',
                    style: body,
                    textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                  'All players: ${everyone.gamesPlayed} games, '
                  '${everyone.gamesWon} won, '
                  '${everyone.gamesPlayed - everyone.gamesWon} lost '
                  '(${_winRate(everyone)} won)\n'
                  'Share of all deals: ${Deals52.fractionText(everyone.gamesPlayed)}',
                  style: body,
                  textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                  'Playing one game every second, it would take about '
                  '${Deals52.yearsAtOnePerSecondText()} years to play them all.',
                  style: small,
                  textAlign: TextAlign.center),
              Text('Assumes every game played was a different deal.',
                  style: small, textAlign: TextAlign.center),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSettings(BuildContext context, Object? data) {
    final prefs = data as SharedPreferences;
    final foreground =
        Settings.colorMapNotifier.value[Settings.COLOR_AREA_APP_FOREGROUND];
    return Column(
      children: [
        Text('Player: ${PlayerSession.currentPlayer.value ?? ''}',
            style: TextStyle(fontSize: 20, color: foreground)),
        FutureBuilder<PlayerStats>(
          future: PlayerSession.stats(),
          builder: (context, snapshot) {
            final stats = snapshot.data ?? const PlayerStats();
            return Column(
              children: [
                Text('Games Played: ${stats.gamesPlayed}',
                    style: TextStyle(fontSize: 20, color: foreground)),
                Text('Games Won: ${stats.gamesWon}',
                    style: TextStyle(fontSize: 20, color: foreground)),
                Text('Games Lost: ${stats.gamesPlayed - stats.gamesWon}',
                    style: TextStyle(fontSize: 20, color: foreground)),
              ],
            );
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
                onPressed: () async {
                  await PlayerSession.resetStats();
                  setState(() {});
                },
                child: const Text('Reset Counts')),
            const SizedBox(width: 10),
            ElevatedButton(
                onPressed: () async {
                  await PlayerSession.signOut();
                  if (!context.mounted) return;
                  //Leaves the current game and returns to "Who's playing?"
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                        builder: (context) => const LoginScreen()),
                    (route) => false,
                  );
                },
                child: const Text('Switch Player')),
          ],
        ),
        ElevatedButton(
            onPressed: () => _changePassword(context),
            child: const Text('Change Password')),

        const SizedBox(height: 10),
        const Divider(),
        _buildDealsProgress(foreground),
        DealsCalculator(foreground: foreground),

        const SizedBox(height: 10),
        const Divider(),
        const SizedBox(height: 10),

        //Add color chooser button for background
        ElevatedButton(
          onPressed: () {
            setState(() {
              showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(
                            width: 180,
                            child: Text('Choose a background color')),
                        //Add an X button for closing this popup
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    ),
                    content: StatefulBuilder(
                      builder: (BuildContext context,
                          void Function(void Function()) setState) {
                        return SingleChildScrollView(
                            child: Column(
                          children: [
                            Row(
                              children: [
                                const Text('Area:'),
                                const SizedBox(width: 12),
                                DropdownButton<String>(
                                    value: selectedAreaForSettingColor,
                                    hint: const Text('[Select]'),
                                    items: Settings.colorMapNotifier.value.keys
                                        .map((e) => DropdownMenuItem(
                                              value: e,
                                              child: Text(e),
                                            ))
                                        .toList(),
                                    onChanged: (selection) {
                                      setState(() {
                                        selectedAreaForSettingColor = selection;
                                      });
                                    }),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Visibility(
                              visible: selectedAreaForSettingColor != null,
                              child: ColorPicker(
                                pickerColor: selectedAreaForSettingColor == null
                                    ? Colors.white
                                    : (Settings.colorMapNotifier.value[
                                            selectedAreaForSettingColor] ??
                                        Colors.white),
                                onColorChanged: (color) {
                                  if (selectedAreaForSettingColor == null) {
                                    return;
                                  }
                                  setState(() {
                                    // Settings.colorMap[selectedAreaForSettingColor!] = color;
                                    Settings.colorMapNotifier.value[
                                        selectedAreaForSettingColor!] = color;
                                  });
                                  Settings.colorMapNotifier.notifyListeners();
                                },
                                pickerAreaHeightPercent: 0.8,
                              ),
                            ),
                            ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },
                                child: const Text('OK'))
                          ],
                        ));
                      },
                    ),
                  );
                },
              );
            });
          },
          child: const Text('Choose Background Color'),
        ),
      ],
    );
  }
}
