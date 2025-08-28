import 'package:flutter/material.dart';
import 'score_page.dart'; // Assuming ScorePage is defined in score_page.dart

class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  _SetupPageState createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  TextEditingController teamAController = TextEditingController();
  TextEditingController teamBController = TextEditingController();
  String tossWinner = '';
  String battingFirst = '';
  int maxOvers = 0;

  // Player controllers
  final List<TextEditingController> _teamAPlayers = List.generate(11, (i) => TextEditingController());
  final List<TextEditingController> _teamBPlayers = List.generate(11, (i) => TextEditingController());

  void _simulateToss() {
    setState(() {
      if (DateTime.now().microsecondsSinceEpoch % 2 == 0) {
        tossWinner = teamAController.text;
      } else {
        tossWinner = teamBController.text;
      }
    });
  }

  List<String> _gatherPlayers(List<TextEditingController> ctrls, String fallbackPrefix) {
    final List<String> names = [];
    for (int i = 0; i < ctrls.length; i++) {
      final n = ctrls[i].text.trim();
      names.add(n.isEmpty ? '$fallbackPrefix ${i + 1}' : n);
    }
    return names;
  }

  void _startMatch() {
    if (tossWinner.isNotEmpty && (battingFirst == 'Batting' || battingFirst == 'Bowling') && maxOvers > 0) {
      String teamBattingFirst;
      if (battingFirst == 'Batting') {
        teamBattingFirst = tossWinner;
      } else {
        teamBattingFirst = tossWinner == teamAController.text ? teamBController.text : teamAController.text;
      }

      final List<String> teamAPlayers = _gatherPlayers(_teamAPlayers, 'Player A');
      final List<String> teamBPlayers = _gatherPlayers(_teamBPlayers, 'Player B');

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ScorePage(
            maxOvers: maxOvers,
            battingFirst: teamBattingFirst,
            teamA: teamAController.text,
            teamB: teamBController.text,
            teamAPlayers: teamAPlayers,
            teamBPlayers: teamBPlayers,
          ),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Incomplete Setup'),
            content: const Text('Please complete the toss and selection process and enter valid overs.'),
            actions: <Widget>[
              TextButton(
                child: const Text('OK'),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          );
        },
      );
    }
  }

  Widget _playersSection(String title, List<TextEditingController> ctrls) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            return TextField(
              controller: ctrls[index],
              decoration: InputDecoration(
                labelText: 'Player ${index + 1}',
                border: const OutlineInputBorder(),
              ),
            );
          },
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemCount: ctrls.length,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                ctrls.add(TextEditingController());
              });
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Player'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup Match'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Welcome to Cricket Scoring App',
              style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                color: Colors.lightBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: teamAController,
              decoration: const InputDecoration(
                labelText: 'Team A',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: teamBController,
              decoration: const InputDecoration(
                labelText: 'Team B',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _simulateToss,
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white, backgroundColor: Colors.lightBlue,
              ),
              child: Text('Simulate Toss'),
            ),
            const SizedBox(height: 16),
            if (tossWinner.isNotEmpty)
              Text(
                'Toss Winner: $tossWinner',
                style: const TextStyle(fontSize: 20, color: Colors.lightBlue),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 16),
            const Text(
              'Choose Batting or Bowling First:',
              style: TextStyle(fontSize: 20,),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      battingFirst = 'Batting';
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white, backgroundColor: battingFirst == 'Batting' ? Colors.orange : Colors.lightBlue,
                  ),
                  child: Text('Batting First'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      battingFirst = 'Bowling';
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white, backgroundColor: battingFirst == 'Bowling' ? Colors.orange : Colors.lightBlue,
                  ),
                  child: Text('Bowling First'),
                ),
              ],
            ),
            const SizedBox(height: 32),
            TextField(
              keyboardType: TextInputType.number,
              onChanged: (value) {
                maxOvers = int.tryParse(value) ?? 0;
              },
              decoration: const InputDecoration(
                labelText: 'Maximum Overs per Team',
                hintText: 'Enter maximum overs',
                border: OutlineInputBorder(),
              ),
            ),
            _playersSection('Team A Players', _teamAPlayers),
            _playersSection('Team B Players', _teamBPlayers),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _startMatch,
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white, backgroundColor: Colors.lightBlue,
              ),
              child: Text('Start Match'),
            ),
          ],
        ),
      ),
    );
  }
}
