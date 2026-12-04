# 52!Solitaire

A Solitaire game made with Flutter. This is for me to avoid ads and to be able 
to do some analysis of the games I play. This is also a great test bed for 
functionality that I may want to implement in other projects.

## Requirements

- Flutter 3.50 or later (stable channel)
- Java 17 or later (Java 25 works)
- Android Studio with the Flutter and Dart plugins
- Android SDK with NDK (Side by side) 28.2.13676358 and Android SDK Command-line Tools
  (install from Tools > SDK Manager > SDK Tools, with "Show Package Details" checked)

Android build tools used by the project: Gradle 9.5.0, Android Gradle Plugin 9.3.1,
Kotlin Gradle Plugin 2.4.20.

## Setting up the project

1. In Android Studio, set File > Settings > Languages & Frameworks > Flutter > Flutter SDK path
   (for example C:\sdk\flutter).
2. Run `flutter pub get` in the project folder.

## Installing on the phone

1. Turn on Wireless Debugging in settings on the phone.
2. In Android Studio, using the search at the top right, search for "Pair Devices Using Wi-Fi".
3. Back on the phone click "Pair device with QR code".
4. Scan the QR code on the computer screen.
NOTE: This may not work if you have updates to install in Android Studio.
NOTE: Pairing only has to be done once, but the connection drops when the phone sleeps,
restarts or changes Wi-Fi networks. Check `flutter devices` and pair again if the phone is missing.
5. Choose the phone in the device dropdown and the main.dart configuration, then click Run.
   Or from a terminal: `flutter devices`, then `flutter run -d <device id>`.
6. To install a copy that stays on the phone: `flutter build apk --release`, then `flutter install`.

## Release Notes

# v2.0 12/4/2026
Players
- Added players: pick or add a player at startup, and game statistics are saved for each player.
- Added a password for each player, needed to sign in or remove the player. Passwords can be changed in Settings.
- The last player is remembered between launches. Use Switch Player in Settings to change players.
- Stats recorded before this version go to the first player created.

Statistics
- Each deal is remembered. If you have played the current deal before, a message below the quote
  shows whether you won or lost it, and how many other players have won it.
- Games Lost is now shown, and games abandoned without a win count as lost.
- Added 52! Progress section in Settings showing what share of the 52! possible deals you and all
  players have played, plus a calculator for how long it would take a group of people to play every deal.

Other changes
- Removed the unused Home button from the bottom navigation bar.
- Fixed a win sometimes being counted twice, and the first game after opening the app not being counted as played.
- Upgraded Android build tools to Gradle 9.5.0, Android Gradle Plugin 9.3.1 and Kotlin 2.4.20,
  which require Flutter 3.50 and Java 17 or later.

# v1.8 12/4/2026
- Fixed bug where dragging a card from a foundation pile sometimes left a duplicate behind.
- Fixed error when dragging a card from the waste pile (or an ace between foundations) onto a foundation.
- Fixed cards in a foundation staying linked to the card placed on them, which could block moving them back to a foundation.

# v1.7 2/1/2025
- Add ability to save game and replay it later.
- Fixed won count bug.

# v1.6 1/29/2025
- Move You Win message to a popup so it doesn't push the quote off the screen.
- Move quotes to a cloud API so they can be changed after release.
- Pull in weather information.
- Change doubleTap to single tap for moving from tableau.
- Added 130 more quotes.

# v1.5 1/27/2025
- Add motivational quotes.
- Set back arrow on Settings page to use foreground color.
- Added feature to double-click on bottom card to move stack. REQUIRES REFACTORING, MOVING TO BACKLOG.
- Fixed issue of moving card between tableau piles makes it not possible to move either the
  moved card or the bottom card to foundation. CANNOT REPRODUCE...
- Changed waste pile click move to single click instead of double click.

# v1.4 1/26/2025
- Added 52! logo image.
- Added color chooser.
- Fixed drag to foundation issue where it was staying connected to the tableau it was dragged from.



