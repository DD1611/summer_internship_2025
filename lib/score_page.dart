import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Added for LogicalKeyboardKey
import 'scorecard_page.dart';

class ScorePage extends StatefulWidget {
  final int maxOvers;
  final String battingFirst;
  final String teamA;
  final String teamB;
  final List<String> teamAPlayers;
  final List<String> teamBPlayers;
  final String initialStriker;
  final String initialNonStriker;
  final String initialBowler;

  const ScorePage(
      {super.key,
      required this.maxOvers,
      required this.battingFirst,
      required this.teamA,
      required this.teamB,
      required this.teamAPlayers,
      required this.teamBPlayers,
      required this.initialStriker,
      required this.initialNonStriker,
      required this.initialBowler});

  @override
  _ScorePageState createState() => _ScorePageState();
}

class PlayerStats {
  PlayerStats({required this.name});
  final String name;
  int runs = 0;
  int balls = 0;
  bool isOut = false;
  String?
      dismissalText; // e.g., "b Bowler", "c Fielder b Bowler", "run out (Fielder)", "c&b Bowler"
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
  int strikerIndexTeamA = 0;
  int nonStrikerIndexTeamA = 0;
  int strikerIndexTeamB = 0;
  int nonStrikerIndexTeamB = 0;
  String currentBowler = '';
  String previousOverBowler = '';
  Map<String, Map<String, int>> bowlingStats =
      {}; // name -> {overs, balls, runs, wickets}
  // Extras tracking
  int teamA_wides = 0, teamA_noBalls = 0, teamA_byes = 0, teamA_legByes = 0;
  int teamB_wides = 0, teamB_noBalls = 0, teamB_byes = 0, teamB_legByes = 0;
  // Batting order tracking (who came to bat and in what order)
  final List<String> battingOrderTeamA = [];
  final List<String> battingOrderTeamB = [];

  @override
  void initState() {
    super.initState();
    currentBattingTeam = widget.battingFirst;
    teamAPlayerStats =
        widget.teamAPlayers.map((e) => PlayerStats(name: e)).toList();
    teamBPlayerStats =
        widget.teamBPlayers.map((e) => PlayerStats(name: e)).toList();
    // set openers and bowler
    if (currentBattingTeam == widget.teamA) {
      strikerIndexTeamA =
          _ensurePlayerExists(teamAPlayerStats, widget.initialStriker);
      nonStrikerIndexTeamA =
          _ensurePlayerExists(teamAPlayerStats, widget.initialNonStriker);
      if (nonStrikerIndexTeamA == strikerIndexTeamA &&
          teamAPlayerStats.length > strikerIndexTeamA + 1) {
        nonStrikerIndexTeamA = strikerIndexTeamA + 1;
      }
      final sName = teamAPlayerStats[strikerIndexTeamA].name;
      final nsName = teamAPlayerStats[nonStrikerIndexTeamA].name;
      if (!battingOrderTeamA.contains(sName)) battingOrderTeamA.add(sName);
      if (!battingOrderTeamA.contains(nsName)) battingOrderTeamA.add(nsName);
    } else {
      strikerIndexTeamB =
          _ensurePlayerExists(teamBPlayerStats, widget.initialStriker);
      nonStrikerIndexTeamB =
          _ensurePlayerExists(teamBPlayerStats, widget.initialNonStriker);
      if (nonStrikerIndexTeamB == strikerIndexTeamB &&
          teamBPlayerStats.length > strikerIndexTeamB + 1) {
        nonStrikerIndexTeamB = strikerIndexTeamB + 1;
      }
      final sName = teamBPlayerStats[strikerIndexTeamB].name;
      final nsName = teamBPlayerStats[nonStrikerIndexTeamB].name;
      if (!battingOrderTeamB.contains(sName)) battingOrderTeamB.add(sName);
      if (!battingOrderTeamB.contains(nsName)) battingOrderTeamB.add(nsName);
    }
    currentBowler = widget.initialBowler;
    _ensureBowlerStats(currentBowler);
  }

  int _ensurePlayerExists(List<PlayerStats> list, String name) {
    final i = list.indexWhere((p) => p.name == name);
    if (i != -1) return i;
    list.add(PlayerStats(name: name));
    return list.length - 1;
  }

  void _ensureBowlerStats(String name) {
    final String key = _currentBowlingTeam() + ':' + name;
    bowlingStats.putIfAbsent(
        key, () => {'overs': 0, 'balls': 0, 'runs': 0, 'wickets': 0});
  }

  String _currentBowlingTeam() =>
      currentBattingTeam == widget.teamA ? widget.teamB : widget.teamA;

  PlayerStats _currentBatterStats() {
    if (currentBattingTeam == widget.teamA) {
      return teamAPlayerStats[strikerIndexTeamA];
    } else {
      return teamBPlayerStats[strikerIndexTeamB];
    }
  }

  void _swapStrike() {
    if (currentBattingTeam == widget.teamA) {
      final int t = strikerIndexTeamA;
      strikerIndexTeamA = nonStrikerIndexTeamA;
      nonStrikerIndexTeamA = t;
    } else {
      final int t = strikerIndexTeamB;
      strikerIndexTeamB = nonStrikerIndexTeamB;
      nonStrikerIndexTeamB = t;
    }
  }

  void _addRun(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction('Added $runs run(s)');
      final batter = _currentBatterStats();
      batter.runs += runs;
      batter.balls += 1;
      final String bk = _currentBowlingTeam() + ':' + currentBowler;
      bowlingStats[bk]!['runs'] = (bowlingStats[bk]!['runs'] ?? 0) + runs;
      if (currentBattingTeam == widget.teamA) {
        teamAScore += runs;
        currentOverEvents.add('$runs');
        if (runs % 2 == 1) {
          _swapStrike();
        }
        _incrementBalls(true);
      } else {
        teamBScore += runs;
        currentOverEvents.add('$runs');
        if (runs % 2 == 1) {
          _swapStrike();
        }
        _incrementBalls(false);
        _checkMatchWin();
      }
      _checkInningsEnd();
    });
  }

  void _addWicket() async {
    // default wicket: bowled
    await _handleWicket(type: 'bowled');
  }

  Future<void> _handleWicket({required String type}) async {
    if (isMatchOver) return;

    String? fielder;
    // For caught or run out, pick fielder from bowling team
    if (type == 'caught' || type == 'run out') {
      final List<String> fielders = _currentBowlingTeam() == widget.teamA
          ? widget.teamAPlayers
          : widget.teamBPlayers;
      await showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: Text(type == 'caught'
                ? 'Select Fielder'
                : 'Run Out - Select Fielder'),
            content: DropdownButtonFormField<String>(
              value: fielder,
              items: fielders
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) => fielder = v,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel')),
              ElevatedButton(
                  onPressed: () {
                    if (fielder == null || fielder!.isEmpty) return;
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Confirm')),
            ],
          );
        },
      );
      if (fielder == null || fielder!.isEmpty) return; // cancelled
    }

    setState(() {
      _recordAction('Wicket: $type');
      final batter = _currentBatterStats();
      batter.isOut = true;
      batter.balls += 1;
      // dismissal text
      String d;
      final String bowlerName = currentBowler;
      if (type == 'bowled') {
        d = 'b $bowlerName';
      } else if (type == 'caught') {
        d = 'c $fielder b $bowlerName';
      } else if (type == 'c&b') {
        d = 'c&b $bowlerName';
      } else {
        // run out
        d = 'run out ($fielder)';
      }
      batter.dismissalText = d;

      // team wickets
      if (currentBattingTeam == widget.teamA) {
        if (teamAWickets < 10) {
          teamAWickets += 1;
          currentOverEvents.add('W');
          _incrementBalls(true);
        }
      } else {
        if (teamBWickets < 10) {
          teamBWickets += 1;
          currentOverEvents.add('W');
          _incrementBalls(false);
        }
      }

      // bowler wickets: except run out
      if (type != 'run out') {
        final String bk = _currentBowlingTeam() + ':' + currentBowler;
        bowlingStats[bk]!['wickets'] = (bowlingStats[bk]!['wickets'] ?? 0) + 1;
      }

      // Check if innings ends before prompting next batter
      _checkInningsEnd();
      if (!isMatchOver) {
        final bool battingA = currentBattingTeam == widget.teamA;
        final int totalPlayers =
            battingA ? teamAPlayerStats.length : teamBPlayerStats.length;
        final int wkts = battingA ? teamAWickets : teamBWickets;
        if (wkts < (totalPlayers - 1)) {
          _promptNextBatter();
        }
      }
    });
  }

  void _addWide(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction('Wide + $runs run(s)');
      final String bk = _currentBowlingTeam() + ':' + currentBowler;
      if (currentBattingTeam == widget.teamA) {
        teamAScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'Wd+$runs' : 'Wd');
        teamA_wides += 1 + runs;
        bowlingStats[bk]!['runs'] = (bowlingStats[bk]!['runs'] ?? 0) + 1 + runs;
      } else {
        teamBScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'Wd+$runs' : 'Wd');
        _checkMatchWin();
        teamB_wides += 1 + runs;
        bowlingStats[bk]!['runs'] = (bowlingStats[bk]!['runs'] ?? 0) + 1 + runs;
      }
      if (runs % 2 == 1) {
        _swapStrike();
      }
    });
  }

  void _addNoBall(int runs, {bool fromBat = true}) {
    if (isMatchOver) return;

    setState(() {
      _recordAction('No Ball + $runs run(s)');
      if (runs > 0 && fromBat) {
        final batter = _currentBatterStats();
        batter.runs += runs; // NB runs credited to batter
      }
      final String bk = _currentBowlingTeam() + ':' + currentBowler;
      bowlingStats[bk]!['runs'] =
          (bowlingStats[bk]!['runs'] ?? 0) + 1 + runs; // add 1 + runs to bowler
      if (currentBattingTeam == widget.teamA) {
        teamAScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'NB+$runs' : 'NB');
        // When fromBat is unchecked, all runs count to NB extras
        teamA_noBalls += fromBat ? 1 : (1 + runs);
      } else {
        teamBScore += 1 + runs;
        currentOverEvents.add(runs > 0 ? 'NB+$runs' : 'NB');
        _checkMatchWin();
        teamB_noBalls += fromBat ? 1 : (1 + runs);
      }
      if (runs % 2 == 1) {
        _swapStrike();
      }
    });
  }

  void _addBye(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction('Bye: $runs run(s)');
      final batter = _currentBatterStats();
      batter.balls += 1; // Byes consume a legal ball
      if (currentBattingTeam == widget.teamA) {
        teamAScore += runs;
        currentOverEvents.add(runs == 1 ? 'B' : '$runs B');
        teamA_byes += runs;
      } else {
        teamBScore += runs;
        currentOverEvents.add(runs == 1 ? 'B' : '$runs B');
        _checkMatchWin();
        teamB_byes += runs;
      }
      if (runs % 2 == 1) {
        _swapStrike();
      }
      _incrementBalls(currentBattingTeam == widget.teamA);
      _checkInningsEnd();
    });
  }

  void _addLegBye(int runs) {
    if (isMatchOver) return;

    setState(() {
      _recordAction('Leg Bye: $runs run(s)');
      final batter = _currentBatterStats();
      batter.balls += 1; // Leg byes consume a legal ball
      if (currentBattingTeam == widget.teamA) {
        teamAScore += runs;
        currentOverEvents.add(runs == 1 ? 'LB' : '$runs LB');
        teamA_legByes += runs;
      } else {
        teamBScore += runs;
        currentOverEvents.add(runs == 1 ? 'LB' : '$runs LB');
        _checkMatchWin();
        teamB_legByes += runs;
      }
      if (runs % 2 == 1) {
        _swapStrike();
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
          _swapStrike();
          _promptNewBowler();
        }
      } else {
        teamBBalls += 1;
        if (teamBBalls == 6) {
          teamBBalls = 0;
          teamBOvers += 1;
          currentOverEvents.clear();
          _swapStrike();
          _promptNewBowler();
        }
      }
      final String bk = _currentBowlingTeam() + ':' + currentBowler;
      final int bowledBalls =
          bowlingStats[bk]!['balls'] = (bowlingStats[bk]!['balls'] ?? 0) + 1;
      if (bowledBalls % 6 == 0) {
        bowlingStats[bk]!['overs'] = (bowlingStats[bk]!['overs'] ?? 0) + 1;
        previousOverBowler = currentBowler;
      }
    });
  }

  void _recordAction([String? actionDescription]) {
    // Limit history to prevent memory issues
    if (history.length >= 50) {
      history.removeAt(0);
    }

    Map<String, dynamic> action = {
      'timestamp': DateTime.now(),
      'description': actionDescription ?? 'Action',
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
          .map((p) => {
                'n': p.name,
                'r': p.runs,
                'b': p.balls,
                'o': p.isOut,
                'd': p.dismissalText
              })
          .toList(),
      'teamBPlayerStats': teamBPlayerStats
          .map((p) => {
                'n': p.name,
                'r': p.runs,
                'b': p.balls,
                'o': p.isOut,
                'd': p.dismissalText
              })
          .toList(),
      'strikerIndexTeamA': strikerIndexTeamA,
      'nonStrikerIndexTeamA': nonStrikerIndexTeamA,
      'strikerIndexTeamB': strikerIndexTeamB,
      'nonStrikerIndexTeamB': nonStrikerIndexTeamB,
      'currentBowler': currentBowler,
      'previousOverBowler': previousOverBowler,
      'bowlingStats':
          bowlingStats.map((k, v) => MapEntry(k, Map<String, int>.from(v))),
      'teamAExtras': {
        'Wd': teamA_wides,
        'NB': teamA_noBalls,
        'B': teamA_byes,
        'LB': teamA_legByes
      },
      'teamBExtras': {
        'Wd': teamB_wides,
        'NB': teamB_noBalls,
        'B': teamB_byes,
        'LB': teamB_legByes
      },
      'battingOrderTeamA': List.from(battingOrderTeamA),
      'battingOrderTeamB': List.from(battingOrderTeamB),
    };
    history.add(action);
  }

  void _undoAction() {
    if (history.isEmpty) return;

    Map<String, dynamic> lastAction = history.removeLast();
    String undoneAction = lastAction['description'] ?? 'Action';

    setState(() {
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
        p.dismissalText = m['d'];
        return p;
      }).toList();
      teamBPlayerStats = teamBList.map((m) {
        final p = PlayerStats(name: m['n']);
        p.runs = m['r'];
        p.balls = m['b'];
        p.isOut = m['o'];
        p.dismissalText = m['d'];
        return p;
      }).toList();
      strikerIndexTeamA = lastAction['strikerIndexTeamA'];
      nonStrikerIndexTeamA = lastAction['nonStrikerIndexTeamA'];
      strikerIndexTeamB = lastAction['strikerIndexTeamB'];
      nonStrikerIndexTeamB = lastAction['nonStrikerIndexTeamB'];
      currentBowler = lastAction['currentBowler'];
      previousOverBowler = lastAction['previousOverBowler'];
      final Map bStats = lastAction['bowlingStats'];
      bowlingStats = bStats.map((k, v) => MapEntry(k as String,
          (v as Map).map((kk, vv) => MapEntry(kk as String, vv as int))));
      final Map aEx = lastAction['teamAExtras'];
      final Map bEx = lastAction['teamBExtras'];
      teamA_wides = aEx['Wd'];
      teamA_noBalls = aEx['NB'];
      teamA_byes = aEx['B'];
      teamA_legByes = aEx['LB'];
      teamB_wides = bEx['Wd'];
      teamB_noBalls = bEx['NB'];
      teamB_byes = bEx['B'];
      teamB_legByes = bEx['LB'];
      battingOrderTeamA
        ..clear()
        ..addAll(List<String>.from(lastAction['battingOrderTeamA']));
      battingOrderTeamB
        ..clear()
        ..addAll(List<String>.from(lastAction['battingOrderTeamB']));
    });

    // Show snackbar with undone action
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Undone: $undoneAction'),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'Redo',
          onPressed: () {
            // Add the action back to history (redo functionality)
            history.add(lastAction);
            setState(() {});
          },
        ),
      ),
    );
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
        _promptSecondInningsOpeners();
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
      strikerIndexTeamA = 0;
      nonStrikerIndexTeamA = 0;
      strikerIndexTeamB = 0;
      nonStrikerIndexTeamB = 0;
      currentBowler = widget.initialBowler;
      previousOverBowler = '';
      bowlingStats.clear();
      teamA_wides = teamA_noBalls = teamA_byes = teamA_legByes = 0;
      teamB_wides = teamB_noBalls = teamB_byes = teamB_legByes = 0;
      battingOrderTeamA.clear();
      battingOrderTeamB.clear();
    });
  }

  void _checkInningsEnd() {
    if (isFirstInnings) {
      if (currentBattingTeam == widget.teamA) {
        final totalPlayers = teamAPlayerStats.length;
        if ((teamAOvers == widget.maxOvers && teamABalls == 0) ||
            teamAWickets >= (totalPlayers - 1)) {
          _endInning();
        }
      } else {
        final totalPlayers = teamBPlayerStats.length;
        if ((teamBOvers == widget.maxOvers && teamBBalls == 0) ||
            teamBWickets >= (totalPlayers - 1)) {
          _endInning();
        }
      }
    } else {
      if (currentBattingTeam == widget.teamA) {
        final totalPlayers = teamAPlayerStats.length;
        if ((teamAOvers == widget.maxOvers && teamABalls == 0) ||
            teamAWickets >= (totalPlayers - 1)) {
          _checkMatchWin();
          isMatchOver = true;
        }
      } else {
        final totalPlayers = teamBPlayerStats.length;
        if ((teamBOvers == widget.maxOvers && teamBBalls == 0) ||
            teamBWickets >= (totalPlayers - 1)) {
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

    return Focus(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.keyZ &&
              history.isNotEmpty) {
            _undoAction();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Scoring - Icons Test'),
            backgroundColor: Colors.blue[800],
            foregroundColor: Colors.white,
            actions: [
              TextButton(
                onPressed: _openScorecard,
                child: const Text(
                  'SCORECARD',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _resetScores,
                child: const Text(
                  'RESET',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Alternative button row for better visibility
                // Container(
                //   padding: const EdgeInsets.all(8.0),
                //   color: Colors.grey[100],
                //   child: Row(
                //     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                //     children: [
                //       ElevatedButton.icon(
                //         onPressed: _openScorecard,
                //         icon: const Icon(Icons.insert_chart_outlined),
                //         label: const Text('Scorecard'),
                //         style: ElevatedButton.styleFrom(
                //           backgroundColor: Colors.green,
                //           foregroundColor: Colors.white,
                //         ),
                //       ),
                //     ],
                //   ),
                // ),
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
                _buildCurrentParticipants(),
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
        ));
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

  Widget _buildCurrentParticipants() {
    final List<PlayerStats> batting = currentBattingTeam == widget.teamA
        ? teamAPlayerStats
        : teamBPlayerStats;
    final int strikerIdx = currentBattingTeam == widget.teamA
        ? strikerIndexTeamA
        : strikerIndexTeamB;
    final int nonStrikerIdx = currentBattingTeam == widget.teamA
        ? nonStrikerIndexTeamA
        : nonStrikerIndexTeamB;
    final PlayerStats striker = batting[strikerIdx];
    final PlayerStats? nonStriker =
        (nonStrikerIdx >= 0 && nonStrikerIdx < batting.length)
            ? batting[nonStrikerIdx]
            : null;
    final Map<String, int> bowl =
        bowlingStats[_currentBowlingTeam() + ':' + currentBowler] ??
            {'overs': 0, 'balls': 0, 'runs': 0, 'wickets': 0};

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('On Field',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sports_cricket, color: Colors.green),
              title: Text('${striker.name}*'),
              subtitle: const Text('Striker'),
              trailing: Text('${striker.runs} (${striker.balls})'),
            ),
          ),
          if (nonStriker != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.sports_cricket, color: Colors.green),
                title: Text(nonStriker.name),
                subtitle: const Text('Non-striker'),
                trailing: Text('${nonStriker.runs} (${nonStriker.balls})'),
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sports),
              title: Text(currentBowler),
              subtitle: const Text('Bowler'),
              trailing: Text(
                  '${bowl['overs']}.${(bowl['balls'] ?? 0) % 6} • ${bowl['runs']} • ${bowl['wickets']}'),
            ),
          ),
        ],
      ),
    );
  }

  void _promptNewBowler() async {
    final String battingTeam = currentBattingTeam;
    final String bowlingTeam =
        battingTeam == widget.teamA ? widget.teamB : widget.teamA;
    final List<String> bowlingPlayers =
        bowlingTeam == widget.teamA ? widget.teamAPlayers : widget.teamBPlayers;
    String? selected;
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('New Over - Select Bowler'),
          content: DropdownButtonFormField<String>(
            value: selected,
            items: bowlingPlayers
                .where((p) => p != previousOverBowler)
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => selected = v,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () {
                  if (selected == null || selected!.isEmpty) return;
                  Navigator.of(ctx).pop();
                },
                child: const Text('Set Bowler'))
          ],
        );
      },
    );
    if (selected != null && selected!.isNotEmpty) {
      setState(() {
        currentBowler = selected!;
        _ensureBowlerStats(currentBowler);
      });
    }
  }

  void _promptNextBatter() async {
    final List<PlayerStats> batting = currentBattingTeam == widget.teamA
        ? teamAPlayerStats
        : teamBPlayerStats;
    String? next;
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('New Batter'),
          content: DropdownButtonFormField<String>(
            value: next,
            items: batting
                .where((p) =>
                    !p.isOut &&
                    p.name !=
                        (currentBattingTeam == widget.teamA
                            ? teamAPlayerStats[strikerIndexTeamA].name
                            : teamBPlayerStats[strikerIndexTeamB].name) &&
                    p.name !=
                        (currentBattingTeam == widget.teamA
                            ? teamAPlayerStats[nonStrikerIndexTeamA].name
                            : teamBPlayerStats[nonStrikerIndexTeamB].name))
                .map(
                    (p) => DropdownMenuItem(value: p.name, child: Text(p.name)))
                .toList(),
            onChanged: (v) => next = v,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () {
                  if (next == null || next!.isEmpty) return;
                  Navigator.of(ctx).pop();
                },
                child: const Text('Confirm'))
          ],
        );
      },
    );
    if (next != null && next!.isNotEmpty) {
      setState(() {
        final idx = _ensurePlayerExists(batting, next!);
        if (currentBattingTeam == widget.teamA) {
          strikerIndexTeamA = idx;
          final name = batting[idx].name;
          if (!battingOrderTeamA.contains(name)) battingOrderTeamA.add(name);
        } else {
          strikerIndexTeamB = idx;
          final name = batting[idx].name;
          if (!battingOrderTeamB.contains(name)) battingOrderTeamB.add(name);
        }
      });
    }
  }

  void _promptSecondInningsOpeners() async {
    final String battingTeam = currentBattingTeam;
    final String bowlingTeam =
        battingTeam == widget.teamA ? widget.teamB : widget.teamA;
    final List<PlayerStats> batting =
        battingTeam == widget.teamA ? teamAPlayerStats : teamBPlayerStats;
    final List<String> bowlingPlayers =
        bowlingTeam == widget.teamA ? widget.teamAPlayers : widget.teamBPlayers;
    String? striker;
    String? nonStriker;
    String? bowler;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('2nd Innings - Set Openers'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: striker,
                  items: batting
                      .map((p) =>
                          DropdownMenuItem(value: p.name, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => striker = v,
                  decoration: const InputDecoration(
                      labelText: 'Striker', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: nonStriker,
                  items: batting
                      .map((p) =>
                          DropdownMenuItem(value: p.name, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => nonStriker = v,
                  decoration: const InputDecoration(
                      labelText: 'Non-striker', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: bowler,
                  items: bowlingPlayers
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => bowler = v,
                  decoration: const InputDecoration(
                      labelText: 'Opening bowler',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                if (striker == null ||
                    nonStriker == null ||
                    bowler == null ||
                    striker == nonStriker) return;
                Navigator.of(ctx).pop();
              },
              child: const Text('Start 2nd Innings'),
            ),
          ],
        );
      },
    );
    setState(() {
      final int sIdx = _ensurePlayerExists(batting, striker!);
      final int nIdx = _ensurePlayerExists(batting, nonStriker!);
      if (battingTeam == widget.teamA) {
        strikerIndexTeamA = sIdx;
        nonStrikerIndexTeamA =
            nIdx == sIdx && batting.length > sIdx + 1 ? sIdx + 1 : nIdx;
        final sName = batting[strikerIndexTeamA].name;
        if (!battingOrderTeamA.contains(sName)) battingOrderTeamA.add(sName);
        final nsName = batting[nonStrikerIndexTeamA].name;
        if (!battingOrderTeamA.contains(nsName)) battingOrderTeamA.add(nsName);
      } else {
        strikerIndexTeamB = sIdx;
        nonStrikerIndexTeamB =
            nIdx == sIdx && batting.length > sIdx + 1 ? sIdx + 1 : nIdx;
        final sName = batting[strikerIndexTeamB].name;
        if (!battingOrderTeamB.contains(sName)) battingOrderTeamB.add(sName);
        final nsName = batting[nonStrikerIndexTeamB].name;
        if (!battingOrderTeamB.contains(nsName)) battingOrderTeamB.add(nsName);
      }
      previousOverBowler = '';
      currentBowler = bowler!;
      _ensureBowlerStats(currentBowler);
    });
  }

  void _openScorecard() {
    Navigator.push(context, MaterialPageRoute(builder: (context) {
      final int teamATotal = teamAScore;
      final int teamBTotal = teamBScore;
      final String teamAOv = '${teamAOvers}.${teamABalls}';
      final String teamBOv = '${teamBOvers}.${teamBBalls}';
      final Map<String, int> aExtras = {
        'Wd': teamA_wides,
        'NB': teamA_noBalls,
        'B': teamA_byes,
        'LB': teamA_legByes
      };
      final Map<String, int> bExtras = {
        'Wd': teamB_wides,
        'NB': teamB_noBalls,
        'B': teamB_byes,
        'LB': teamB_legByes
      };
      return ScorecardPage(
        teamA: widget.teamA,
        teamB: widget.teamB,
        teamAPlayers: teamAPlayerStats,
        teamBPlayers: teamBPlayerStats,
        bowlingStats: bowlingStats,
        battingOrderTeamA: battingOrderTeamA,
        battingOrderTeamB: battingOrderTeamB,
        teamATotal: teamATotal,
        teamBTOTAL: teamBTotal,
        teamAOvers: teamAOv,
        teamBOvers: teamBOv,
        teamAExtras: aExtras,
        teamBExtras: bExtras,
      );
    }));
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
                    onPressed: _endInning,
                    icon: const Icon(Icons.flag),
                    label:
                        Text(isFirstInnings ? 'End 1st Innings' : 'End Match'),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: history.isNotEmpty ? _undoAction : null,
                  icon: const Icon(Icons.undo),
                  label: Text('Undo (${history.length})'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        history.isNotEmpty ? Colors.orange : Colors.grey,
                    side: BorderSide(
                      color: history.isNotEmpty ? Colors.orange : Colors.grey,
                    ),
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
                  minimumSize: const Size.fromHeight(20)),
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
                          onPressed: () => Navigator.of(ctx).pop()),
                    ],
                  ),
                ),
                _build3x3Grid(pickers, maxWidth: 340, buttonMinHeight: 20),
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
          bool fromBat = true;
          final runs = await showModalBottomSheet<int>(
            context: context,
            isScrollControlled: true,
            builder: (ctx) {
              bool localFromBat = true;
              return SafeArea(
                child: StatefulBuilder(
                  builder: (ctx, setSB) => SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              const Text('No Ball + runs',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                              const Spacer(),
                              IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () => Navigator.of(ctx).pop()),
                            ],
                          ),
                        ),
                        CheckboxListTile(
                            value: localFromBat,
                            onChanged: (v) => setSB(() {
                                  localFromBat = v ?? true;
                                }),
                            title: const Text('From bat'),
                            controlAffinity: ListTileControlAffinity.leading),
                        _build3x3Grid([
                          for (final r in [0, 1, 2, 3, 4, 5, 6])
                            ElevatedButton(
                              onPressed: () {
                                fromBat = localFromBat;
                                Navigator.of(ctx).pop(r);
                              },
                              style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(44)),
                              child: Text('$r',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                            ),
                        ], maxWidth: 340, buttonMinHeight: 44),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
          if (runs != null) _addNoBall(runs, fromBat: fromBat);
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
      ElevatedButton(
        onPressed: () async {
          final runs = await _pickRunsBottomSheet(title: 'Leg Byes');
          if (runs != null) _addLegBye(runs);
        },
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        child: const Text('LB'),
      ),
    ];
    return _build3x3Grid(buttons, buttonMinHeight: 48);
  }

  Widget _wicketPanel() {
    final List<Widget> buttons = [
      ElevatedButton(
          onPressed: () => _handleWicket(type: 'bowled'),
          child: const Text('Bowled')),
      ElevatedButton(
          onPressed: () => _handleWicket(type: 'caught'),
          child: const Text('Caught')),
      ElevatedButton(
          onPressed: () => _handleWicket(type: 'run out'),
          child: const Text('Run Out')),
      ElevatedButton(
          onPressed: () => _handleWicket(type: 'c&b'),
          child: const Text('Caught & Bowled')),
    ];
    return _build3x3Grid(buttons, buttonMinHeight: 48);
  }
}
