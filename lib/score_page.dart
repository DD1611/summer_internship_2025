import 'package:flutter/material.dart';

class ScorePage extends StatefulWidget {
  final int maxOvers;
  final String battingFirst;
  final String teamA;
  final String teamB;
  final List<String> teamAPlayers;
  final List<String> teamBPlayers;

  const ScorePage(
      {super.key,
      required this.maxOvers,
      required this.battingFirst,
      required this.teamA,
      required this.teamB,
      required this.teamAPlayers,
      required this.teamBPlayers});

  @override
  _ScorePageState createState() => _ScorePageState();
}

class PlayerStats {
  PlayerStats({required this.name});
  final String name;
  int runs = 0;
  int balls = 0;
  bool isOut = false;
}

class _ScorePageState extends State<ScorePage> {
  int teamAScore = 0;
  int teamBScore = 0;
  int teamAWickets = 0;
  int teamBWickets = 0;
  int teamAOvers = 0;
  int teamBOvers = 0;
  int teamABalls = 0;
  int teamBBalls = 0;
  bool isMatchOver = false;
  bool isFirstInnings = true;
  String matchResult = '';
  String currentBattingTeam = '';
  int target = 0;
  List<String> currentOverEvents = [];

  // For Undo Feature
  List<Map<String, dynamic>> history = [];

  // Player state
  late List<PlayerStats> teamAPlayerStats;
  late List<PlayerStats> teamBPlayerStats;
  int currentBatterIndexTeamA = 0;
  int currentBatterIndexTeamB = 0;

  @override
  void initState() {
    super.initState();
    currentBattingTeam = widget.battingFirst;
    teamAPlayerStats =
        widget.teamAPlayers.map((e) => PlayerStats(name: e)).toList();
    teamBPlayerStats =
        widget.teamBPlayers.map((e) => PlayerStats(name: e)).toList();
  }

  PlayerStats _currentBatterStats() {
    if (currentBattingTeam == widget.teamA) {
      return teamAPlayerStats[currentBatterIndexTeamA];
    } else {
      return teamBPlayerStats[currentBatterIndexTeamB];
    }
  }

  void _advanceToNextBatter() {
    if (currentBattingTeam == widget.teamA) {
      for (int i = currentBatterIndexTeamA + 1;
          i < teamAPlayerStats.length;
          i++) {
        if (!teamAPlayerStats[i].isOut) {
          currentBatterIndexTeamA = i;
          return;
        }
      }
    } else {
      for (int i = currentBatterIndexTeamB + 1;
          i < teamBPlayerStats.length;
          i++) {
        if (!teamBPlayerStats[i].isOut) {
          currentBatterIndexTeamB = i;
          return;
        }
      }
    }
  }

  void _addRun(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction();
      final batter = _currentBatterStats();
      batter.runs += runs;
      batter.balls += 1;
      if (currentBattingTeam == widget.teamA) {
        teamAScore += runs;
        currentOverEvents.add('$runs');
        _incrementBalls(true);
      } else {
        teamBScore += runs;
        currentOverEvents.add('$runs');
        _incrementBalls(false);
        _checkMatchWin();
      }
      _checkInningsEnd();
    });
  }

  void _addWicket() {
    if (isMatchOver) return;

    setState(() {
      _recordAction();
      final batter = _currentBatterStats();
      batter.isOut = true;
      batter.balls += 1;
      if (currentBattingTeam == widget.teamA) {
        if (teamAWickets < 10) {
          teamAWickets += 1;
          currentOverEvents.add('W');
          _incrementBalls(true);
          _advanceToNextBatter();
        }
      } else {
        if (teamBWickets < 10) {
          teamBWickets += 1;
          currentOverEvents.add('W');
          _incrementBalls(false);
          _advanceToNextBatter();
        }
      }
      _checkInningsEnd();
    });
  }

  void _addWide(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction();
      if (currentBattingTeam == widget.teamA) {
        teamAScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'Wd+$runs' : 'Wd');
      } else {
        teamBScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'Wd+$runs' : 'Wd');
        _checkMatchWin();
      }
    });
  }

  void _addNoBall(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction();
      if (runs > 0) {
        final batter = _currentBatterStats();
        batter.runs += runs; // NB runs credited to batter
      }
      if (currentBattingTeam == widget.teamA) {
        teamAScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'NB+$runs' : 'NB');
      } else {
        teamBScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'NB+$runs' : 'NB');
        _checkMatchWin();
      }
    });
  }

  void _addBye(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction();
      final batter = _currentBatterStats();
      batter.balls += 1; // Byes consume a legal ball
      if (currentBattingTeam == widget.teamA) {
        teamAScore += runs;
        currentOverEvents.add(runs == 1 ? 'B' : '$runs B');
      } else {
        teamBScore += runs;
        currentOverEvents.add(runs == 1 ? 'B' : '$runs B');
        _checkMatchWin();
      }
      _incrementBalls(currentBattingTeam == widget.teamA);
      _checkInningsEnd();
    });
  }

  // ignore: unused_element
  void _addLegBye(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction();
      final batter = _currentBatterStats();
      batter.balls += 1; // Leg byes consume a legal ball
      if (currentBattingTeam == widget.teamA) {
        teamAScore += runs;
        currentOverEvents.add(runs == 1 ? 'LB' : '$runs LB');
      } else {
        teamBScore += runs;
        currentOverEvents.add(runs == 1 ? 'LB' : '$runs LB');
        _checkMatchWin();
      }
      _incrementBalls(currentBattingTeam == widget.teamA);
      _checkInningsEnd();
    });
  }

  void _incrementBalls(bool isTeamA) {
    if (isMatchOver) return;

    setState(() {
      if (isTeamA) {
        teamABalls += 1;
        if (teamABalls == 6) {
          teamABalls = 0;
          teamAOvers += 1;
          currentOverEvents.clear();
        }
      } else {
        teamBBalls += 1;
        if (teamBBalls == 6) {
          teamBBalls = 0;
          teamBOvers += 1;
          currentOverEvents.clear();
        }
      }
    });
  }

  void _recordAction() {
    Map<String, dynamic> action = {
      'teamAScore': teamAScore,
      'teamBScore': teamBScore,
      'teamAWickets': teamAWickets,
      'teamBWickets': teamBWickets,
      'teamAOvers': teamAOvers,
      'teamBOvers': teamBOvers,
      'teamABalls': teamABalls,
      'teamBBalls': teamBBalls,
      'currentBattingTeam': currentBattingTeam,
      'isFirstInnings': isFirstInnings,
      'isMatchOver': isMatchOver,
      'matchResult': matchResult,
      'target': target,
      'currentOverEvents': List.from(currentOverEvents),
      // Shallow snapshot of player stats
      'teamAPlayerStats': teamAPlayerStats
          .map((p) => {'n': p.name, 'r': p.runs, 'b': p.balls, 'o': p.isOut})
          .toList(),
      'teamBPlayerStats': teamBPlayerStats
          .map((p) => {'n': p.name, 'r': p.runs, 'b': p.balls, 'o': p.isOut})
          .toList(),
      'currentBatterIndexTeamA': currentBatterIndexTeamA,
      'currentBatterIndexTeamB': currentBatterIndexTeamB,
    };
    history.add(action);
  }

  void _undoAction() {
    if (history.isEmpty) return;

    setState(() {
      Map<String, dynamic> lastAction = history.removeLast();
      teamAScore = lastAction['teamAScore'];
      teamBScore = lastAction['teamBScore'];
      teamAWickets = lastAction['teamAWickets'];
      teamBWickets = lastAction['teamBWickets'];
      teamAOvers = lastAction['teamAOvers'];
      teamBOvers = lastAction['teamBOvers'];
      teamABalls = lastAction['teamABalls'];
      teamBBalls = lastAction['teamBBalls'];
      currentBattingTeam = lastAction['currentBattingTeam'];
      isFirstInnings = lastAction['isFirstInnings'];
      isMatchOver = lastAction['isMatchOver'];
      matchResult = lastAction['matchResult'];
      target = lastAction['target'];
      currentOverEvents = List.from(lastAction['currentOverEvents']);
      // Restore players
      final List teamAList = lastAction['teamAPlayerStats'];
      final List teamBList = lastAction['teamBPlayerStats'];
      teamAPlayerStats = teamAList.map((m) {
        final p = PlayerStats(name: m['n']);
        p.runs = m['r'];
        p.balls = m['b'];
        p.isOut = m['o'];
        return p;
      }).toList();
      teamBPlayerStats = teamBList.map((m) {
        final p = PlayerStats(name: m['n']);
        p.runs = m['r'];
        p.balls = m['b'];
        p.isOut = m['o'];
        return p;
      }).toList();
      currentBatterIndexTeamA = lastAction['currentBatterIndexTeamA'];
      currentBatterIndexTeamB = lastAction['currentBatterIndexTeamB'];
    });
  }

  void _endInning() {
    if (isFirstInnings) {
      setState(() {
        isFirstInnings = false;
        target = currentBattingTeam == widget.teamA
            ? teamAScore + 1
            : teamBScore + 1;
        currentBattingTeam =
            widget.teamA == currentBattingTeam ? widget.teamB : widget.teamA;
        currentOverEvents.clear();
      });
    } else {
      setState(() {
        _checkMatchWin();
        isMatchOver = true;
      });
    }
  }

  void _resetScores() {
    setState(() {
      teamAScore = 0;
      teamBScore = 0;
      teamAWickets = 0;
      teamBWickets = 0;
      teamAOvers = 0;
      teamBOvers = 0;
      teamABalls = 0;
      teamBBalls = 0;
      isFirstInnings = true;
      isMatchOver = false;
      matchResult = '';
      currentBattingTeam = widget.battingFirst;
      target = 0;
      history.clear();
      currentOverEvents.clear();
      teamAPlayerStats =
          widget.teamAPlayers.map((e) => PlayerStats(name: e)).toList();
      teamBPlayerStats =
          widget.teamBPlayers.map((e) => PlayerStats(name: e)).toList();
      currentBatterIndexTeamA = 0;
      currentBatterIndexTeamB = 0;
    });
  }

  void _checkInningsEnd() {
    if (isFirstInnings) {
      if (currentBattingTeam == widget.teamA) {
        if ((teamAOvers == widget.maxOvers && teamABalls == 0) ||
            teamAWickets == 10) {
          _endInning();
        }
      } else {
        if ((teamBOvers == widget.maxOvers && teamBBalls == 0) ||
            teamBWickets == 10) {
          _endInning();
        }
      }
    } else {
      if (currentBattingTeam == widget.teamA) {
        if ((teamAOvers == widget.maxOvers && teamABalls == 0) ||
            teamAWickets == 10) {
          _checkMatchWin();
          isMatchOver = true;
        }
      } else {
        if ((teamBOvers == widget.maxOvers && teamBBalls == 0) ||
            teamBWickets == 10) {
          _checkMatchWin();
          isMatchOver = true;
        }
      }
    }
  }

  void _checkMatchWin() {
    if (!isFirstInnings) {
      if (currentBattingTeam == widget.teamA) {
        if (teamAScore >= target) {
          isMatchOver = true;
          matchResult = '${widget.teamA} wins the match!';
        } else if ((teamAOvers == widget.maxOvers && teamABalls == 0) ||
            teamAWickets == 10) {
          isMatchOver = true;
          matchResult = '${widget.teamB} wins the match!';
        }
      } else {
        if (teamBScore >= target) {
          isMatchOver = true;
          matchResult = '${widget.teamB} wins the match!';
        } else if ((teamBOvers == widget.maxOvers && teamBBalls == 0) ||
            teamBWickets == 10) {
          isMatchOver = true;
          matchResult = '${widget.teamA} wins the match!';
        }
      }
    }
  }

  double _calcRequiredRunRate(int runsNeeded, int ballsRemaining) {
    if (runsNeeded <= 0) return 0.0;
    if (ballsRemaining <= 0) return double.infinity;
    return (runsNeeded * 6) / ballsRemaining;
  }

  @override
  Widget build(BuildContext context) {
    int runsNeeded;
    int ballsRemaining;

    if (currentBattingTeam == widget.teamA) {
      ballsRemaining = (widget.maxOvers * 6) - (teamAOvers * 6 + teamABalls);
      runsNeeded = target - teamAScore;
    } else {
      ballsRemaining = (widget.maxOvers * 6) - (teamBOvers * 6 + teamBBalls);
      runsNeeded = target - teamBScore;
    }

    if (runsNeeded == 1 && isMatchOver) {
      matchResult = 'Match Tied';
    }

    final bool isTeamABatting = currentBattingTeam == widget.teamA;
    final int battingScore = isTeamABatting ? teamAScore : teamBScore;
    final int battingWkts = isTeamABatting ? teamAWickets : teamBWickets;
    final int battingOvers = isTeamABatting ? teamAOvers : teamBOvers;
    final int battingBalls = isTeamABatting ? teamABalls : teamBBalls;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scoring'),
        actions: [
          IconButton(icon: const Icon(Icons.restore), onPressed: _undoAction),
          IconButton(
              icon: const Icon(Icons.restart_alt), onPressed: _resetScores),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopScoreboard(
              battingTeam: currentBattingTeam,
              bowlingTeam: isTeamABatting ? widget.teamB : widget.teamA,
              score: battingScore,
              wickets: battingWkts,
              overs: battingOvers,
              balls: battingBalls,
            ),
            _buildTargetInfo(
                runsNeeded: runsNeeded, ballsRemaining: ballsRemaining),
            _buildCurrentOverTimeline(),
            _buildBattingScorecard(),
            if (isMatchOver)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Text(
                  matchResult,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _buildActionBar(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopScoreboard({
    required String battingTeam,
    required String bowlingTeam,
    required int score,
    required int wickets,
    required int overs,
    required int balls,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: const BoxDecoration(
        color: Color(0xFF0D47A1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '$battingTeam vs $bowlingTeam',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                isFirstInnings ? '1st Inns' : '2nd Inns',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$score/$wickets',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Text(
                'Ov $overs.$balls',
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const Spacer(),
              if (!isFirstInnings)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Target $target',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetInfo(
      {required int runsNeeded, required int ballsRemaining}) {
    if (isFirstInnings) {
      return Container(
        width: double.infinity,
        color: const Color(0xFFE3F2FD),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.sports_cricket, color: Color(0xFF0D47A1)),
            const SizedBox(width: 8),
            Text('${widget.maxOvers} overs match'),
          ],
        ),
      );
    }

    final int need = runsNeeded.clamp(0, 1 << 31);
    final int balls = ballsRemaining.clamp(0, 1 << 31);
    final double rrr = _calcRequiredRunRate(need, balls);

    return Container(
      width: double.infinity,
      color: const Color(0xFFE3F2FD),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.flag, color: Color(0xFF0D47A1)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                'Need $need off $balls (RRR ${rrr.isFinite ? rrr.toStringAsFixed(2) : '—'})'),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentOverTimeline() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('This Over',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: currentOverEvents.isEmpty
                ? [
                    Chip(
                        label: const Text('—'),
                        backgroundColor: Colors.grey.shade200),
                  ]
                : currentOverEvents
                    .map((e) => Chip(
                          label: Text(e),
                          backgroundColor: _chipColorForEvent(e),
                          labelStyle: TextStyle(
                            color: _chipTextColorForEvent(e),
                            fontWeight: FontWeight.w600,
                          ),
                        ))
                    .toList(),
          ),
        ],
      ),
    );
  }

  Color _chipColorForEvent(String e) {
    if (e == '4' || e == '6' || e.startsWith('NB') || e.startsWith('Wd'))
      return const Color(0xFFFBE9E7);
    if (e == 'W') return const Color(0xFFFFEBEE);
    return const Color(0xFFE8F5E9);
  }

  Color _chipTextColorForEvent(String e) {
    if (e == '4' || e == '6') return const Color(0xFFD84315);
    if (e == 'W') return const Color(0xFFC62828);
    if (e.startsWith('NB') || e.startsWith('Wd'))
      return const Color(0xFF6A1B9A);
    return const Color(0xFF1B5E20);
  }

  Widget _buildBattingScorecard() {
    final List<PlayerStats> batting = currentBattingTeam == widget.teamA
        ? teamAPlayerStats
        : teamBPlayerStats;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Batting - $currentBattingTeam',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              final p = batting[index];
              final bool isOnStrike = (currentBattingTeam == widget.teamA &&
                      index == currentBatterIndexTeamA) ||
                  (currentBattingTeam == widget.teamB &&
                      index == currentBatterIndexTeamB);
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Icon(p.isOut ? Icons.close : Icons.sports_cricket,
                    color: p.isOut ? Colors.redAccent : Colors.green),
                title: Row(
                  children: [
                    Expanded(
                        child: Text(p.name, overflow: TextOverflow.ellipsis)),
                    if (isOnStrike && !p.isOut)
                      const Text('*',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                trailing: Text('${p.runs} (${p.balls})'),
                subtitle: Text(p.isOut ? 'Out' : 'Not out'),
              );
            },
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemCount: batting.length,
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar() {
    return Container(
      padding: const EdgeInsets.only(top: 8, left: 12, right: 12, bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, -2)),
        ],
      ),
      child: DefaultTabController(
        length: 3,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const TabBar(
                indicator: BoxDecoration(
                  color: Color(0xFF0D47A1),
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.black87,
                tabs: [
                  Tab(text: 'Runs'),
                  Tab(text: 'Extras'),
                  Tab(text: 'Wicket'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 280,
              child: TabBarView(
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _runsPanel(),
                  _extrasPanel(),
                  _wicketPanel(),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _undoAction,
                    icon: const Icon(Icons.undo),
                    label: const Text('Undo'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _endInning,
                    icon: const Icon(Icons.flag),
                    label:
                        Text(isFirstInnings ? 'End 1st Innings' : 'End Match'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _build3x3Grid(List<Widget> items,
      {double maxWidth = 360,
      double buttonMinHeight = 48,
      bool scrollable = false}) {
    final List<Widget> cells = List<Widget>.from(items);
    while (cells.length < 9) {
      cells.add(const SizedBox.shrink());
    }
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          padding: const EdgeInsets.all(12),
          shrinkWrap: !scrollable,
          physics: scrollable
              ? const AlwaysScrollableScrollPhysics()
              : const NeverScrollableScrollPhysics(),
          children: cells
              .map((w) => w is ElevatedButton
                  ? SizedBox(height: buttonMinHeight, child: w)
                  : w)
              .toList(),
        ),
      ),
    );
  }

  Widget _runsPanel() {
    // Order with 6 before 5, and include 7
    final List<int> order = [0, 1, 2, 3, 4, 6, 5, 7];
    final List<Widget> buttons = [
      for (final r in order)
        ElevatedButton(
          onPressed: () => _addRun(r),
          style:
              ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: Text('$r',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
    ];
    return _build3x3Grid(buttons, buttonMinHeight: 48, scrollable: true);
  }

  Future<int?> _pickRunsBottomSheet({required String title}) async {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final List<Widget> pickers = [
          for (final r in [0, 1, 2, 3, 4, 5, 6])
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(r),
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44)),
              child: Text('$r',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
        ];
        return SafeArea(
          child: SingleChildScrollView(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                _build3x3Grid(pickers, maxWidth: 340, buttonMinHeight: 44),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _extrasPanel() {
    final List<Widget> buttons = [
      ElevatedButton(
        onPressed: () async {
          final runs = await _pickRunsBottomSheet(title: 'Wide + runs');
          if (runs != null) _addWide(runs);
        },
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        child: const Text('Wd'),
      ),
      ElevatedButton(
        onPressed: () async {
          final runs = await _pickRunsBottomSheet(title: 'No Ball + runs');
          if (runs != null) _addNoBall(runs);
        },
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        child: const Text('NB'),
      ),
      ElevatedButton(
        onPressed: () async {
          final runs = await _pickRunsBottomSheet(title: 'Byes');
          if (runs != null) _addBye(runs);
        },
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        child: const Text('B'),
      ),
    ];
    return _build3x3Grid(buttons, buttonMinHeight: 48);
  }

  Widget _wicketPanel() {
    final List<Widget> buttons = [
      ElevatedButton.icon(
        onPressed: _addWicket,
        icon: const Icon(Icons.close),
        label: const Text('Wicket'),
        style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            minimumSize: const Size.fromHeight(48)),
      ),
    ];
    return _build3x3Grid(buttons, buttonMinHeight: 48);
  }
}
