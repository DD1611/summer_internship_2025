import 'package:flutter/material.dart';
import 'score_page.dart'; // Assuming ScorePage is defined in score_page.dart
import 'dart:math';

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

  // Player controllers (start empty; scorer can add as needed)
  final List<TextEditingController> _teamAPlayers = [];
  final List<TextEditingController> _teamBPlayers = [];

  void _simulateToss() {
    setState(() {
      final r = Random().nextBool();
      tossWinner = r ? teamAController.text : teamBController.text;
    });
  }

  List<String> _gatherPlayers(
      List<TextEditingController> ctrls, String fallbackPrefix) {
    final List<String> names = [];
    for (int i = 0; i < ctrls.length; i++) {
      final n = ctrls[i].text.trim();
      names.add(n.isEmpty ? '$fallbackPrefix ${i + 1}' : n);
    }
    return names;
  }

  Future<void> _openTeamEditor(
      {required String teamLabel,
      required List<TextEditingController> ctrls}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSB) => SafeArea(
            child: Padding(
              padding:
                  EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text('Edit $teamLabel Players',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          const Spacer(),
                          IconButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: const Icon(Icons.close)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          return Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: ctrls[index],
                                  decoration: InputDecoration(
                                    labelText: 'Player ${index + 1}',
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () {
                                  setSB(() {
                                    ctrls.removeAt(index);
                                  });
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          );
                        },
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemCount: ctrls.length,
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            setSB(() {
                              ctrls.add(TextEditingController());
                            });
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Add Player'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<Map<String, String>?> _collectOpenersAndBowler(
      {required String battingTeam,
      required String bowlingTeam,
      required List<String> batPlayers,
      required List<String> bowlPlayers}) async {
    final TextEditingController strikerCtrl = TextEditingController();
    final TextEditingController nonStrikerCtrl = TextEditingController();
    final TextEditingController bowlerCtrl = TextEditingController();
    String? striker;
    String? nonStriker;
    String? bowler;
    return showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Set Openers and Bowler'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Batting: $battingTeam'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: striker,
                  items: batPlayers
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => striker = v,
                  decoration: const InputDecoration(
                      labelText: 'Striker', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: nonStriker,
                  items: batPlayers
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => nonStriker = v,
                  decoration: const InputDecoration(
                      labelText: 'Non-striker', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                Text('Bowling: $bowlingTeam'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: bowler,
                  items: bowlPlayers
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => bowler = v,
                  decoration: const InputDecoration(
                      labelText: 'Opening bowler',
                      border: OutlineInputBorder()),
                ),
                if (batPlayers.isEmpty) ...[
                  const SizedBox(height: 8),
                  TextField(
                      controller: strikerCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Striker (free text)',
                          border: OutlineInputBorder())),
                  const SizedBox(height: 8),
                  TextField(
                      controller: nonStrikerCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Non-striker (free text)',
                          border: OutlineInputBorder())),
                ],
                if (bowlPlayers.isEmpty) ...[
                  const SizedBox(height: 8),
                  TextField(
                      controller: bowlerCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Opening bowler (free text)',
                          border: OutlineInputBorder())),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final s = striker ?? strikerCtrl.text.trim();
                final ns = nonStriker ?? nonStrikerCtrl.text.trim();
                final b = bowler ?? bowlerCtrl.text.trim();
                if (s.isEmpty || ns.isEmpty || b.isEmpty || s == ns) return;
                Navigator.of(ctx)
                    .pop({'striker': s, 'nonStriker': ns, 'bowler': b});
              },
              child: const Text('Start'),
            ),
          ],
        );
      },
    );
  }

  void _startMatch() {
    if (tossWinner.isNotEmpty &&
        (battingFirst == 'Batting' || battingFirst == 'Bowling') &&
        maxOvers > 0) {
      String teamBattingFirst;
      if (battingFirst == 'Batting') {
        teamBattingFirst = tossWinner;
      } else {
        teamBattingFirst = tossWinner == teamAController.text
            ? teamBController.text
            : teamAController.text;
      }

      final List<String> teamAPlayers =
          _gatherPlayers(_teamAPlayers, 'Player A');
      final List<String> teamBPlayers =
          _gatherPlayers(_teamBPlayers, 'Player B');

      final String battingTeam = teamBattingFirst;
      final String bowlingTeam = battingTeam == teamAController.text
          ? teamBController.text
          : teamAController.text;
      final List<String> battingPlayers =
          battingTeam == teamAController.text ? teamAPlayers : teamBPlayers;
      final List<String> bowlingPlayers =
          bowlingTeam == teamAController.text ? teamAPlayers : teamBPlayers;

      _collectOpenersAndBowler(
              battingTeam: battingTeam,
              bowlingTeam: bowlingTeam,
              batPlayers: battingPlayers,
              bowlPlayers: bowlingPlayers)
          .then((selection) {
        if (selection == null) return;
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
              initialStriker: selection['striker']!,
              initialNonStriker: selection['nonStriker']!,
              initialBowler: selection['bowler']!,
            ),
          ),
        );
      });
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Incomplete Setup'),
            content: const Text(
                'Please complete the toss and selection process and enter valid overs.'),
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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openTeamEditor(
                        teamLabel: 'Team A', ctrls: _teamAPlayers),
                    icon: const Icon(Icons.group_add),
                    label: const Text('Add Team A Details'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openTeamEditor(
                        teamLabel: 'Team B', ctrls: _teamBPlayers),
                    icon: const Icon(Icons.group_add),
                    label: const Text('Add Team B Details'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _simulateToss,
              style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.lightBlue),
              child: const Text('Simulate Toss'),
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
              style: TextStyle(
                fontSize: 20,
              ),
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
                      foregroundColor: Colors.white,
                      backgroundColor: battingFirst == 'Batting'
                          ? Colors.orange
                          : Colors.lightBlue),
                  child: const Text('Batting First'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      battingFirst = 'Bowling';
                    });
                  },
                  style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: battingFirst == 'Bowling'
                          ? Colors.orange
                          : Colors.lightBlue),
                  child: const Text('Bowling First'),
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
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _startMatch,
              style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.lightBlue),
              child: const Text('Start Match'),
            ),
          ],
        ),
      ),
    );
  }
}
