import 'package:flutter/material.dart';

class PlayerStatsLite {
  final String name;
  final int runs;
  final int balls;
  final bool isOut;
  const PlayerStatsLite({required this.name, required this.runs, required this.balls, required this.isOut});
}

class ScorecardPage extends StatelessWidget {
  final String teamA;
  final String teamB;
  final List<dynamic> teamAPlayers; // PlayerStats
  final List<dynamic> teamBPlayers; // PlayerStats
  final Map<String, Map<String, int>> bowlingStats; // name -> stats
  final List<String>? battingOrderTeamA;
  final List<String>? battingOrderTeamB;
  final int? teamATotal;
  final int? teamBTOTAL;
  final String? teamAOvers;
  final String? teamBOvers;
  final Map<String, int>? teamAExtras; // {Wd, NB, B, LB}
  final Map<String, int>? teamBExtras;

  const ScorecardPage({super.key, required this.teamA, required this.teamB, required this.teamAPlayers, required this.teamBPlayers, required this.bowlingStats, this.battingOrderTeamA, this.battingOrderTeamB, this.teamATotal, this.teamBTOTAL, this.teamAOvers, this.teamBOvers, this.teamAExtras, this.teamBExtras});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scorecard')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Batting - $teamA'),
            _battingTable(teamAPlayers, battingOrderTeamA),
            _teamSummaryRow(team: teamA, total: teamATotal, overs: teamAOvers, extras: teamAExtras),
            const SizedBox(height: 16),
            _sectionTitle('Batting - $teamB'),
            _battingTable(teamBPlayers, battingOrderTeamB),
            _teamSummaryRow(team: teamB, total: teamBTOTAL, overs: teamBOvers, extras: teamBExtras),
            const SizedBox(height: 16),
            _sectionTitle('Bowling'),
            _bowlingSplitTables(bowlingStats, teamA, teamB),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );

  Widget _battingTable(List<dynamic> players, List<String>? order) {
    final List<dynamic> sorted = List.from(players);
    if (order != null && order.isNotEmpty) {
      sorted.sort((a, b) {
        final ai = order.indexOf(a.name);
        final bi = order.indexOf(b.name);
        if (ai == -1 && bi == -1) return 0;
        if (ai == -1) return 1;
        if (bi == -1) return -1;
        return ai.compareTo(bi);
      });
    }
    return Card(
      child: Column(
        children: [
          _tableHeader(['Batter', 'R', 'B']),
          const Divider(height: 1),
          for (final p in sorted)
            ListTile(
              dense: true,
              title: Text(p.name),
              trailing: SizedBox(
                width: 100,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text('${p.runs}', textAlign: TextAlign.right),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: 40,
                      child: Text('${p.balls}', textAlign: TextAlign.right),
                    ),
                  ],
                ),
              ),
              subtitle: Text(
                p.isOut
                    ? ((p.dismissalText != null && (p.dismissalText as String).isNotEmpty)
                        ? (p.dismissalText as String)
                        : 'Out')
                    : 'Not out',
              ),
            ),
        ],
      ),
    );
  }

  Widget _bowlingSplitTables(Map<String, Map<String, int>> bowlers, String teamA, String teamB) {
    final List<MapEntry<String, Map<String, int>>> teamABowlers = bowlers.entries.where((e) => e.key.startsWith('$teamA:')).toList();
    final List<MapEntry<String, Map<String, int>>> teamBBowlers = bowlers.entries.where((e) => e.key.startsWith('$teamB:')).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Bowling - $teamA'),
        _bowlingTableFor(teamABowlers),
        const SizedBox(height: 12),
        _sectionTitle('Bowling - $teamB'),
        _bowlingTableFor(teamBBowlers),
      ],
    );
  }

  Widget _bowlingTableFor(List<MapEntry<String, Map<String, int>>> bowlers) {
    return Card(
      child: Column(
        children: [
          _tableHeader(['Bowler', 'O', 'R', 'W']),
          const Divider(height: 1),
          for (final entry in bowlers)
            ListTile(
              dense: true,
              title: Text(entry.key.split(':').last),
              trailing: SizedBox(
                width: 180,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${entry.value['overs'] ?? 0}.${(entry.value['balls'] ?? 0) % 6}',
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: 40,
                      child: Text('${entry.value['runs'] ?? 0}', textAlign: TextAlign.right),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: 40,
                      child: Text('${entry.value['wickets'] ?? 0}', textAlign: TextAlign.right),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tableHeader(List<String> cols) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(cols[0], style: const TextStyle(fontWeight: FontWeight.w600))),
          for (int i = 1; i < cols.length; i++) ...[
            SizedBox(
              width: cols[i] == 'O' ? 56 : 40,
              child: Text(cols[i], textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 20),
          ]
        ],
      ),
    );
  }

  Widget _teamSummaryRow({required String team, int? total, String? overs, Map<String,int>? extras}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Text('$team ${total ?? '—'} (${overs ?? '—'})', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Text('Extras: ${_formatExtras(extras)}', style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _formatExtras(Map<String,int>? e) {
    if (e == null) return '—';
    final wd = e['Wd'] ?? 0, nb = e['NB'] ?? 0, b = e['B'] ?? 0, lb = e['LB'] ?? 0;
    return '${wd+nb+b+lb} (Wd $wd, NB $nb, B $b, LB $lb)';
  }
}

