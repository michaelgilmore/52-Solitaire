import 'package:flutter/material.dart';
import 'package:gsolitaire/game_screen.dart';
import 'package:gsolitaire/player_session.dart';
import 'package:gsolitaire/settings.dart';

/// "Who's playing?" screen: pick an existing player or add a new one.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  List<String> _players = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadPlayers() async {
    final players = await PlayerSession.repository.listPlayers();
    setState(() {
      _players = players;
    });
  }

  void _openGame() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const GameScreen()),
    );
  }

  Future<void> _signIn(String name) async {
    //Players created before v2.0 have no password yet, so set one first
    if (!await PlayerSession.repository.hasPassword(name)) {
      if (!mounted) return;
      final newPassword = await showDialog<String>(
        context: context,
        builder: (context) => PasswordDialog(
          title: 'Set a password for $name',
          confirm: true,
        ),
      );
      if (newPassword == null) return;
      await PlayerSession.repository.setPassword(name, newPassword);
      await PlayerSession.signIn(name, newPassword);
      if (mounted) _openGame();
      return;
    }

    if (!mounted) return;
    final password = await showDialog<String>(
      context: context,
      builder: (context) => PasswordDialog(
        title: 'Password for $name',
        validate: (password) async =>
            await PlayerSession.signIn(name, password)
                ? null
                : 'Wrong password',
      ),
    );
    if (password != null && mounted) _openGame();
  }

  Future<void> _addPlayer() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    if (_players.any((p) => p.toLowerCase() == name.toLowerCase())) {
      setState(() => _error = '$name is already a player');
      return;
    }
    final password = await showDialog<String>(
      context: context,
      builder: (context) => PasswordDialog(
        title: 'Choose a password for $name',
        confirm: true,
      ),
    );
    if (password == null) return;

    await PlayerSession.repository.addPlayer(name, password);
    await PlayerSession.signIn(name, password);
    _nameController.clear();
    if (mounted) _openGame();
  }

  Future<void> _confirmRemove(String name) async {
    //Only someone who knows the password can remove a player
    if (await PlayerSession.repository.hasPassword(name)) {
      if (!mounted) return;
      final password = await showDialog<String>(
        context: context,
        builder: (context) => PasswordDialog(
          title: 'Password for $name',
          validate: (password) async =>
              await PlayerSession.repository.checkPassword(name, password)
                  ? null
                  : 'Wrong password',
        ),
      );
      if (password == null) return;
    }

    if (!mounted) return;
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove $name?'),
        content: Text('This deletes $name and their game statistics.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (remove == true) {
      await PlayerSession.repository.removePlayer(name);
      await _loadPlayers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Settings.colorMapNotifier.value;
    final foreground =
        colors[Settings.COLOR_AREA_APP_FOREGROUND] ?? Colors.white;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors[Settings.COLOR_AREA_APP_BAR],
        foregroundColor: foreground,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset('assets/images/52!-logo.png', width: 40, height: 40),
            const SizedBox(width: 6),
            const Text('Solitaire'),
          ],
        ),
      ),
      backgroundColor: colors[Settings.COLOR_AREA_APP_BACKGROUND],
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text("Who's playing?",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, color: foreground)),
                const SizedBox(height: 16),
                for (final player in _players)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(player),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remove player',
                        onPressed: () => _confirmRemove(player),
                      ),
                      onTap: () => _signIn(player),
                    ),
                  ),
                const SizedBox(height: 24),
                Text(_players.isEmpty ? 'Add a player' : 'New player',
                    style: TextStyle(fontSize: 16, color: foreground)),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  style: TextStyle(color: foreground),
                  decoration: InputDecoration(
                    hintText: 'Name',
                    hintStyle: TextStyle(color: foreground.withOpacity(0.6)),
                    errorText: _error,
                    enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: foreground)),
                    focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: foreground, width: 2)),
                  ),
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _addPlayer(),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _addPlayer,
                  child: const Text('Add and play'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for a password. Returns the password, or null if cancelled.
///
/// With [confirm] the password must be typed twice (for choosing a new one).
/// With [validate] the dialog stays open and shows the error it returns until
/// the password is accepted (return null to accept).
class PasswordDialog extends StatefulWidget {
  final String title;
  final bool confirm;
  final Future<String?> Function(String password)? validate;

  const PasswordDialog(
      {super.key, required this.title, this.confirm = false, this.validate});

  @override
  State<PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<PasswordDialog> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;
  bool _checking = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _passwordController.text;
    //No complexity rules, but it can't be blank
    if (password.isEmpty) {
      setState(() => _error = 'Enter a password');
      return;
    }
    if (widget.confirm && password != _confirmController.text) {
      setState(() => _error = "Passwords don't match");
      return;
    }
    if (widget.validate != null) {
      setState(() => _checking = true);
      final error = await widget.validate!(password);
      if (!mounted) return;
      if (error != null) {
        setState(() {
          _checking = false;
          _error = error;
          _passwordController.clear();
        });
        return;
      }
    }
    if (mounted) Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _passwordController,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Password',
              errorText: widget.confirm ? null : _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => widget.confirm ? null : _submit(),
          ),
          if (widget.confirm)
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirm password',
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _submit(),
            ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        TextButton(
            onPressed: _checking ? null : _submit,
            child: const Text('OK')),
      ],
    );
  }
}
