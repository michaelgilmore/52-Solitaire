import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gsolitaire/deals_52.dart';

/// Works out how long it would take a number of people, each playing at a
/// given pace, to play all 52! deals.
class DealsCalculator extends StatefulWidget {
  final Color? foreground;

  const DealsCalculator({super.key, this.foreground});

  @override
  State<DealsCalculator> createState() => _DealsCalculatorState();
}

class _DealsCalculatorState extends State<DealsCalculator> {
  //How many seconds each "per" choice covers
  static const Map<String, double> _periods = {
    'minute': 60,
    'hour': 60 * 60,
    'day': 24 * 60 * 60,
    'week': 7 * 24 * 60 * 60,
  };

  final _peopleController = TextEditingController(text: '1');
  final _gamesController = TextEditingController(text: '10');
  String _period = 'day';

  @override
  void dispose() {
    _peopleController.dispose();
    _gamesController.dispose();
    super.dispose();
  }

  static double? _parse(String text) {
    final value = double.tryParse(text.replaceAll(',', '').trim());
    return (value == null || value <= 0 || value.isInfinite) ? null : value;
  }

  InputDecoration _decoration(String label) {
    final foreground = widget.foreground ?? Colors.white;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: foreground),
      isDense: true,
      enabledBorder:
          OutlineInputBorder(borderSide: BorderSide(color: foreground)),
      focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: foreground, width: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foreground = widget.foreground;
    final body = TextStyle(fontSize: 14, color: foreground);

    final people = _parse(_peopleController.text);
    final games = _parse(_gamesController.text);

    String result;
    if (people == null || games == null) {
      result = 'Enter a number of people and games greater than zero.';
    } else {
      final gamesPerYear =
          people * games * Deals52.secondsPerYear / _periods[_period]!;
      result = 'It would take about '
          '${Deals52.yearsToPlayAllText(gamesPerYear)} years to play every deal.\n'
          "That's ${Deals52.timesAgeOfUniverseText(gamesPerYear)} times "
          'the age of the universe.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          Text('How long would it take?',
              style: TextStyle(fontSize: 16, color: foreground)),
          const SizedBox(height: 10),
          TextField(
            controller: _peopleController,
            style: body,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,]'))],
            decoration: _decoration('Number of people'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _gamesController,
                  style: body,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                  ],
                  decoration: _decoration('Games each person plays'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Text('per', style: body),
              const SizedBox(width: 10),
              DropdownButton<String>(
                value: _period,
                style: body,
                dropdownColor: Colors.grey[800],
                items: [
                  for (final period in _periods.keys)
                    DropdownMenuItem(value: period, child: Text(period)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _period = value);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(result, style: body, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
