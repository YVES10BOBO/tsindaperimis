import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/exam_config.dart';
import '../data/content_repository.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/celebration.dart';
import '../widgets/common.dart';
import '../widgets/question_picture.dart';
import '../widgets/question_report.dart';
import '../widgets/sign_backdrop.dart';

String formatDuration(Duration d) {
  final String m = d.inMinutes.toString().padLeft(2, '0');
  final String s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

void startExam(BuildContext context, {bool replace = false}) {
  final List<Question> questions =
      ContentRepository.instance.buildExam(ExamConfig.questionCount);
  if (questions.length < ExamConfig.questionCount) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content:
              Text('Ongeramo ibibazo byemejwe mbere yo gutangira ikizamini.')),
    );
    return;
  }
  final MaterialPageRoute<void> route = MaterialPageRoute<void>(
      builder: (_) => ExamCountdownScreen(questions: questions));
  if (replace) {
    Navigator.of(context).pushReplacement(route);
  } else {
    Navigator.of(context).push(route);
  }
}

// =====================================================================
// Intangiriro y'ikizamini (tab)
// =====================================================================
class ExamIntroScreen extends StatelessWidget {
  const ExamIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: <Widget>[
          Text('Ikizamini cy\'igerageza',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          SizedBox(height: 6),
          Text(
            'Gisa n\'ikizamini nyirizina: usubiza ibibazo byose, amanota n\'ibisubizo ukabibona urangije.',
            style:
                TextStyle(color: AppColors.muted, fontSize: 14.5, height: 1.4),
          ),
          SizedBox(height: 18),
          AppCard(
            color: AppColors.purpleSoft,
            borderColor: AppColors.purpleBorder,
            child: Column(
              children: <Widget>[
                IconBadge(
                    icon: Icons.assignment,
                    color: Colors.white,
                    background: AppColors.purple,
                    size: 56),
                SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                        child: _ExamFact(
                            value: '${ExamConfig.questionCount}',
                            label: 'Ibibazo')),
                    Expanded(
                        child: _ExamFact(
                            value: '${ExamConfig.durationMinutes}',
                            label: 'Iminota')),
                    Expanded(
                        child: _ExamFact(
                            value:
                                '${ExamConfig.passScore}/${ExamConfig.questionCount}',
                            label: 'Gutsinda')),
                  ],
                ),
                SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.purple),
                  onPressed: () => startExam(context),
                  icon: Icon(Icons.play_arrow),
                  label: Text('Tangira ikizamini'),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Amabwiriza',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                SizedBox(height: 8),
                _Rule(
                    'Ibibazo bitoranywa mu bibazwa mu kizamini gusa (nta bumenyi bw\'inyongera bwa mekanike).'),
                _Rule('Ushobora gusimbuka ikibazo ukazakigarukaho.'),
                _Rule(
                    'Ikimenyetso "Uzagaruka" kigufasha kwibuka ibibazo ushidikanya.'),
                _Rule('Igihe nikirangira, ikizamini kirangira ubwacyo.'),
                _Rule(
                    'Imiterere y\'ikizamini ni iy\'urugero: igenzure n\'amabwiriza ya Polisi.'),
              ],
            ),
          ),
          SizedBox(height: 22),
          SectionTitle('Ibizamini biheruka'),
          SizedBox(height: 8),
          if (state.examResults.isEmpty)
            EmptyState(
              icon: Icons.history,
              title: 'Nta kizamini urakora',
              message: 'Ibisubizo by\'ibizamini byawe bizagaragara hano.',
            )
          else
            for (final ExamResult r in state.examResults.take(5))
              Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: ExamHistoryTile(result: r),
              ),
          if (state.examResults.length > 5)
            SeeAllExamsButton(count: state.examResults.length),
        ],
      ),
    );
  }
}

class _ExamFact extends StatelessWidget {
  const _ExamFact({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        SizedBox(height: 2),
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 13)),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.check_circle_outline,
                size: 18, color: AppColors.primary),
          ),
          SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(height: 1.4))),
        ],
      ),
    );
  }
}

/// "Reba ibizamini byose": shown under the latest 5 exams.
class SeeAllExamsButton extends StatelessWidget {
  const SeeAllExamsButton({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ExamHistoryScreen()),
        ),
        icon: Icon(Icons.history),
        label: Text('Reba ibizamini byose ($count)'),
      ),
    );
  }
}

/// Ibizamini byose wakoze, bishya mbere; byubakwa uko umanuka.
class ExamHistoryScreen extends StatelessWidget {
  const ExamHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<ExamResult> results = AppScope.of(context).examResults;
    return Scaffold(
      appBar: AppBar(title: Text('Ibizamini byose (${results.length})')),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: results.length,
        separatorBuilder: (_, __) => SizedBox(height: 10),
        itemBuilder: (BuildContext context, int i) =>
            ExamHistoryTile(result: results[i]),
      ),
    );
  }
}

class ExamHistoryTile extends StatelessWidget {
  const ExamHistoryTile({super.key, required this.result});

  final ExamResult result;

  @override
  Widget build(BuildContext context) {
    final bool passed = result.passed;
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radius: 14,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
            builder: (_) =>
                ExamResultScreen(result: result, fromHistory: true)),
      ),
      child: Row(
        children: <Widget>[
          Text('${result.score}/${result.total}',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          SizedBox(width: 14),
          Expanded(
            child: Text(
                '${formatDate(result.date)} · ${formatDuration(result.timeUsed)}',
                style: TextStyle(color: AppColors.muted, fontSize: 13)),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: passed ? AppColors.successSoft : AppColors.errorSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(passed ? 'Watsinze' : 'Ntiwatsinze',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: passed ? AppColors.success : AppColors.error)),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Ikizamini nyirizina
// =====================================================================
class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.questions});

  final List<Question> questions;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  static final Duration _limit = Duration(minutes: ExamConfig.durationMinutes);

  late final List<int?> _answers =
      List<int?>.filled(widget.questions.length, null);
  final Set<int> _flagged = <int>{};
  // Questions the learner has already left, so an empty one counts as skipped.
  final Set<int> _visited = <int>{};
  int _index = 0;
  Duration _left = _limit;
  Timer? _timer;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 1), (Timer t) {
      if (!mounted) return;
      if (_left.inSeconds <= 1) {
        t.cancel();
        _submit();
      } else {
        setState(() => _left -= Duration(seconds: 1));
        _timeWarning(_left.inSeconds);
      }
    });
  }

  /// Warns the learner when time is running out (message + vibration).
  void _timeWarning(int seconds) {
    if (seconds == 300 || seconds == 120 || seconds == 60) {
      HapticFeedback.heavyImpact();
      final String text = seconds == 300
          ? 'Hasigaye iminota 5'
          : (seconds == 120 ? 'Hasigaye iminota 2' : 'Hasigaye umunota 1');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Row(children: <Widget>[
            const Icon(Icons.timer_outlined, color: Colors.white),
            const SizedBox(width: 10),
            Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          backgroundColor:
              seconds <= 120 ? AppColors.error : const Color(0xFFD97706),
          duration: const Duration(seconds: 3),
        ));
    } else if (seconds <= 10 && seconds > 0) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _answeredCount => _answers.where((int? a) => a != null).length;

  void _goTo(int i) => setState(() {
        _visited.add(_index);
        _index = i;
      });

  /// Uko buri kibazo gihagaze. Ntibigaragaza niba igisubizo ari cyo,
  /// nk'uko bigenda mu kizamini nyacyo.
  _QuestionState _stateOf(int i) {
    if (_flagged.contains(i)) return _QuestionState.flagged;
    if (_answers[i] != null) return _QuestionState.answered;
    if (_visited.contains(i) && i != _index) return _QuestionState.skipped;
    return _QuestionState.unseen;
  }

  int _countOf(_QuestionState state) => <int>[
        for (int i = 0; i < _answers.length; i++)
          if (_stateOf(i) == state) i
      ].length;

  void _submit() {
    if (_submitted) return;
    _submitted = true;
    _timer?.cancel();
    final ExamResult result = ExamResult(
      date: DateTime.now(),
      questions: widget.questions,
      answers: List<int?>.of(_answers),
      timeUsed: _limit - _left,
      passScore: ExamConfig.passScore,
    );
    final AppState appState = AppScope.of(context);
    appState.addExamResult(result);
    appState.consumeGoalReached();
    // Close an open picture, dialog or sheet first, so that the result replaces
    // the exam itself when the time runs out.
    final ModalRoute<Object?>? examRoute = ModalRoute.of(context);
    if (examRoute != null) {
      Navigator.of(context).popUntil((Route<dynamic> r) => r == examRoute);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ExamResultScreen(result: result)),
    );
  }

  Future<void> _confirmSubmit() async {
    final List<int> missing = <int>[
      for (int i = 0; i < _answers.length; i++)
        if (_answers[i] == null) i
    ];
    final String? choice = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Soza ikizamini?'),
        content: Text(<String>[
          if (missing.isEmpty)
            'Wasubije ibibazo byose.'
          else
            'Ntiwasubije ibibazo ${missing.length}: ${missing.map((int i) => i + 1).join(', ')}. Ibitasubijwe bibarwa nk\'amakosa.',
          if (_flagged.isNotEmpty)
            'Ufite ibibazo ${_flagged.length} washyizeho "Uzagaruka".',
        ].join('\n\n')),
        actions: <Widget>[
          if (missing.isNotEmpty)
            PressScale(
                child: TextButton(
                    onPressed: () => Navigator.pop(ctx, 'review'),
                    child: Text('Subira ku cya ${missing.first + 1}')))
          else
            PressScale(
                child: TextButton(
                    onPressed: () => Navigator.pop(ctx), child: Text('Oya'))),
          PressScale(
              child: TextButton(
                  onPressed: () => Navigator.pop(ctx, 'submit'),
                  child: Text('Soza'))),
        ],
      ),
    );
    if (choice == 'submit') {
      _submit();
    } else if (choice == 'review') {
      _goTo(missing.first);
    }
  }

  Future<void> _confirmExit() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Kuva mu kizamini?'),
        content: Text('Ibisubizo byawe ntibizabikwa.'),
        actions: <Widget>[
          PressScale(
              child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Guma'))),
          PressScale(
              child: TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Va mo'))),
        ],
      ),
    );
    if (ok == true && mounted) {
      _timer?.cancel();
      Navigator.of(context).pop();
    }
  }

  void _openNavigator() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Wasubije $_answeredCount kuri ${widget.questions.length}',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (int i = 0; i < widget.questions.length; i++)
                    _NavCell(
                      number: i + 1,
                      state: _stateOf(i),
                      current: i == _index,
                      onTap: () {
                        Navigator.pop(ctx);
                        _goTo(i);
                      },
                    ),
                ],
              ),
              SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: <Widget>[
                  for (final _QuestionState s in _QuestionState.values)
                    _Legend(color: s.color, label: s.label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Question q = widget.questions[_index];
    final int total = widget.questions.length;
    final bool last = _index == total - 1;
    final int secsLeft = _left.inSeconds;
    // Dark blue normally, orange from 5 minutes left, red from 2 minutes left.
    final Color timeColor = secsLeft <= 120
        ? AppColors.error
        : (secsLeft <= 300 ? const Color(0xFFD97706) : AppColors.primaryDark);
    final bool flagged = _flagged.contains(_index);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Va mu kizamini',
          icon: Icon(Icons.close),
          onPressed: _confirmExit,
        ),
        title: Text('Ikibazo ${_index + 1} / $total',
            style: TextStyle(fontSize: 17)),
        actions: <Widget>[
          Center(
            child: Container(
              margin: EdgeInsets.only(right: 12),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: timeColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.timer_outlined, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(formatDuration(_left),
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures()
                          ])),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: _ExamProgress(
                states: <_QuestionState>[
                  for (int i = 0; i < total; i++) _stateOf(i)
                ],
                current: _index,
                answered: _answeredCount,
                skipped: _countOf(_QuestionState.skipped),
                flagged: _flagged.length,
                onTap: _openNavigator,
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 16),
                children: <Widget>[
                  if (q.sign != null || q.imagePath != null) ...<Widget>[
                    AppCard(
                        child: QuestionPicture(
                            type: q.sign,
                            imagePath: q.imagePath,
                            signSize: 112,
                            label: q.signLabel)),
                    SizedBox(height: 16),
                  ],
                  Text(q.text,
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          height: 1.4)),
                  SizedBox(height: 16),
                  for (int i = 0; i < q.options.length; i++)
                    OptionTile(
                      letter: optionLetter(i),
                      text: q.options[i],
                      state: _answers[_index] == i
                          ? OptionState.selected
                          : OptionState.neutral,
                      onTap: () => setState(() => _answers[_index] = i),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: <Widget>[
                  IconButton.outlined(
                    tooltip: 'Ibibazo byose',
                    onPressed: _openNavigator,
                    icon: Icon(Icons.grid_view),
                  ),
                  SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: flagged ? 'Kuraho "Uzagaruka"' : 'Uzagaruka',
                    style: IconButton.styleFrom(
                      backgroundColor: flagged ? AppColors.warningSoft : null,
                    ),
                    onPressed: () => setState(() {
                      if (!_flagged.remove(_index)) _flagged.add(_index);
                    }),
                    icon: Icon(flagged ? Icons.flag : Icons.outlined_flag,
                        color: flagged ? AppColors.warning : null),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: PressScale(
                        child: OutlinedButton(
                      onPressed: _index == 0 ? null : () => _goTo(_index - 1),
                      child: Text('Ibanza'),
                    )),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: PressScale(
                        child: ElevatedButton(
                      style: last
                          ? ElevatedButton.styleFrom(
                              backgroundColor: AppColors.purple)
                          : null,
                      onPressed:
                          last ? _confirmSubmit : () => _goTo(_index + 1),
                      child: Text(last ? 'Soza' : 'Ikurikira'),
                    )),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _QuestionState {
  answered('Wasubije'),
  flagged('Uzagaruka'),
  skipped('Wasimbutse'),
  unseen('Ntiwarakigeraho');

  const _QuestionState(this.label);
  final String label;

  Color get color => switch (this) {
        _QuestionState.answered => AppColors.primary,
        _QuestionState.flagged => AppColors.warning,
        _QuestionState.skipped => AppColors.muted,
        _QuestionState.unseen => AppColors.border,
      };
}

/// Umurongo w'ikizamini: igice kimwe kuri buri kibazo. Kanda urebe ibibazo byose.
class _ExamProgress extends StatelessWidget {
  const _ExamProgress({
    required this.states,
    required this.current,
    required this.answered,
    required this.skipped,
    required this.flagged,
    required this.onTap,
  });

  final List<_QuestionState> states;
  final int current;
  final int answered;
  final int skipped;
  final int flagged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Wasubije $answered kuri ${states.length}, wasimbutse $skipped, '
          'uzagaruka $flagged. Kanda urebe ibibazo byose.',
      child: PressScale(
          child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: <Widget>[
              SizedBox(
                height: 12,
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < states.length; i++) ...<Widget>[
                      Expanded(
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 250),
                          height: i == current ? 12 : 7,
                          decoration: BoxDecoration(
                            color: states[i].color,
                            borderRadius: BorderRadius.circular(4),
                            border: i == current
                                ? Border.all(color: AppColors.purple, width: 2)
                                : null,
                          ),
                        ),
                      ),
                      if (i < states.length - 1) SizedBox(width: 3),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 8),
              Row(
                children: <Widget>[
                  _Legend(
                      color: _QuestionState.answered.color,
                      label: 'Wasubije $answered'),
                  if (skipped > 0) ...<Widget>[
                    SizedBox(width: 12),
                    _Legend(
                        color: _QuestionState.skipped.color,
                        label: 'Wasimbutse $skipped'),
                  ],
                  if (flagged > 0) ...<Widget>[
                    SizedBox(width: 12),
                    _Legend(
                        color: _QuestionState.flagged.color,
                        label: 'Uzagaruka $flagged'),
                  ],
                  Spacer(),
                  Icon(Icons.grid_view, size: 16, color: AppColors.muted),
                ],
              ),
            ],
          ),
        ),
      )),
    );
  }
}

class _NavCell extends StatelessWidget {
  const _NavCell({
    required this.number,
    required this.state,
    required this.current,
    required this.onTap,
  });

  final int number;
  final _QuestionState state;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool filled = state != _QuestionState.unseen;
    final Color bg = filled ? state.color : AppColors.background;
    final Color fg = filled ? Colors.white : AppColors.text;
    return PressScale(
        child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 48,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: current ? AppColors.purple : AppColors.border,
              width: current ? 2 : 1),
        ),
        child: Text('$number',
            style: TextStyle(fontWeight: FontWeight.w700, color: fg)),
      ),
    ));
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
        ),
        SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 13, color: AppColors.muted)),
      ],
    );
  }
}

// =====================================================================
// Ibisubizo
// =====================================================================
class ExamResultScreen extends StatelessWidget {
  const ExamResultScreen(
      {super.key, required this.result, this.fromHistory = false});

  final ExamResult result;
  final bool fromHistory;

  @override
  Widget build(BuildContext context) {
    final ContentRepository repo = ContentRepository.instance;
    final bool passed = result.passed;
    final int wrong = result.total - result.score;

    // Uko yitwaye muri buri cyiciro
    final Map<String, List<int>> byCat = <String, List<int>>{};
    for (int i = 0; i < result.questions.length; i++) {
      final List<int> v =
          byCat.putIfAbsent(result.questions[i].categoryId, () => <int>[0, 0]);
      v[1]++;
      if (result.isCorrect(i)) v[0]++;
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: fromHistory,
        title: Text('Ibisubizo'),
      ),
      body: Stack(
        children: <Widget>[
          ListView(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: <Widget>[
              _ResultHero(result: result, animate: !fromHistory),
              SizedBox(height: 20),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Uko witwaye mu byiciro',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    SizedBox(height: 12),
                    for (final MapEntry<String, List<int>> e
                        in byCat.entries) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(child: Text(repo.categoryById(e.key).title)),
                          Text('${e.value[0]}/${e.value[1]}',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      SizedBox(height: 6),
                      AppProgressBar(
                        value: e.value[0] / e.value[1],
                        color: e.value[0] / e.value[1] >= 0.6
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 20),
              if (wrong > 0)
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => ExamReviewScreen(result: result)),
                  ),
                  icon: Icon(Icons.fact_check_outlined),
                  label: Text('Reba amakosa yawe ($wrong)'),
                ),
              SizedBox(height: 12),
              PressScale(
                  child: OutlinedButton(
                onPressed: () => startExam(context, replace: true),
                child: Text('Ongera ugerageze'),
              )),
              SizedBox(height: 4),
              PressScale(
                  child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Subira inyuma'),
              )),
            ],
          ),
          if (passed && !fromHistory)
            const Positioned.fill(child: Celebration()),
        ],
      ),
    );
  }
}

// =====================================================================
// Kubara 3-2-1 mbere y'ikizamini
// =====================================================================
class ExamCountdownScreen extends StatefulWidget {
  const ExamCountdownScreen({super.key, required this.questions});

  final List<Question> questions;

  @override
  State<ExamCountdownScreen> createState() => _ExamCountdownScreenState();
}

class _ExamCountdownScreenState extends State<ExamCountdownScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800));
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 24));
  Timer? _timer;
  int _step = 3; // 3, 2, 1, then 0 = "Tangira!"

  @override
  void initState() {
    super.initState();
    _loop.repeat();
    _show();
    _timer = Timer.periodic(const Duration(milliseconds: 900), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_step == 0) {
        t.cancel();
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (_, __, ___) =>
                ExamScreen(questions: widget.questions),
            transitionsBuilder: (_, Animation<double> a, __, Widget child) =>
                FadeTransition(opacity: a, child: child),
          ),
        );
        return;
      }
      setState(() => _step--);
      _show();
    });
  }

  void _show() {
    if (_step == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pop.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> scale = Tween<double>(begin: 0.45, end: 1)
        .animate(CurvedAnimation(parent: _pop, curve: Curves.elasticOut));
    final Animation<double> ring =
        CurvedAnimation(parent: _pop, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF0B3C66),
              Color(0xFF0F4C81),
              Color(0xFF14609F)
            ],
          ),
        ),
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: SignBackdrop(animation: _loop)),
            SafeArea(
              child: Column(
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style:
                          TextButton.styleFrom(foregroundColor: Colors.white),
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Reka'),
                    ),
                  ),
                  const Spacer(),
                  const Text('Ikizamini kigiye gutangira',
                      style: TextStyle(
                          color: Color(0xFFBFE3F7),
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        // Ring that expands and fades on every number.
                        AnimatedBuilder(
                          animation: ring,
                          builder: (BuildContext context, Widget? child) =>
                              Opacity(
                            opacity: (1 - ring.value) * 0.6,
                            child: Container(
                              width: 120 + ring.value * 90,
                              height: 120 + ring.value * 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFF6CC8F3), width: 3),
                              ),
                            ),
                          ),
                        ),
                        ScaleTransition(
                          scale: scale,
                          child: Text(
                            _step == 0 ? 'Tangira!' : '$_step',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: _step == 0 ? 48 : 120,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '${ExamConfig.questionCount} ibibazo · ${ExamConfig.durationMinutes} iminota',
                    style:
                        const TextStyle(color: Color(0xFFBFE3F7), fontSize: 15),
                  ),
                  const Spacer(),
                  const Spacer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Umutwe w'ibisubizo: impeta yuzura, igikombe, n'ubutumwa
// =====================================================================
class _ResultHero extends StatefulWidget {
  const _ResultHero({required this.result, required this.animate});

  final ExamResult result;
  final bool animate;

  @override
  State<_ResultHero> createState() => _ResultHeroState();
}

class _ResultHeroState extends State<_ResultHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _c.forward();
      if (widget.result.passed) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    } else {
      _c.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Animation<double> _part(double begin, double end,
          [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _c, curve: Interval(begin, end, curve: curve));

  @override
  Widget build(BuildContext context) {
    final bool passed = widget.result.passed;
    final Color color = passed ? AppColors.success : AppColors.error;
    final Animation<double> badge = _part(0.0, 0.5, Curves.elasticOut);
    final Animation<double> ringIn = _part(0.1, 0.7);
    final Animation<double> text = _part(0.55, 0.95);

    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext context, Widget? _) {
        return Column(
          children: <Widget>[
            const SizedBox(height: 8),
            // Award badge: a golden cup when passed, an encouraging arrow when not.
            Transform.scale(
              scale: badge.value.clamp(0.0, 1.3),
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: passed
                        ? const <Color>[Color(0xFFFFD84D), Color(0xFFF59E0B)]
                        : const <Color>[Color(0xFFFFB46B), Color(0xFFEF6C3E)],
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                        color: (passed
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFEF6C3E))
                            .withAlpha(110),
                        blurRadius: 22,
                        offset: const Offset(0, 8)),
                  ],
                ),
                child: Icon(passed ? Icons.emoji_events : Icons.trending_up,
                    size: 40, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            ProgressRing(
              value: widget.result.ratio * ringIn.value,
              size: 150,
              stroke: 12,
              fontSize: 30,
              color: color,
              label: '${widget.result.score}/${widget.result.total}',
            ),
            const SizedBox(height: 16),
            Opacity(
              opacity: text.value,
              child: Transform.translate(
                offset: Offset(0, (1 - text.value) * 14),
                child: Column(
                  children: <Widget>[
                    Text(passed ? 'Watsinze!' : 'Ntiwatsinze',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: color)),
                    const SizedBox(height: 6),
                    Text(
                      passed
                          ? 'Wabikoze neza! Ufite amanota ahagije yo gutsinda.'
                          : 'Ntucike intege. Reba amakosa yawe, hanyuma wongere ugerageze.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.bodyText, fontSize: 15, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(widget.result.ratio * 100).round()}% · Igihe wakoresheje: ${formatDuration(widget.result.timeUsed)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ExamReviewScreen extends StatelessWidget {
  const ExamReviewScreen({super.key, required this.result});

  final ExamResult result;

  @override
  Widget build(BuildContext context) {
    final List<int> wrong = <int>[
      for (int i = 0; i < result.questions.length; i++)
        if (!result.isCorrect(i)) i,
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Amakosa yawe')),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: wrong.length,
        separatorBuilder: (_, __) => SizedBox(height: 12),
        itemBuilder: (BuildContext context, int n) {
          final int i = wrong[n];
          final Question q = result.questions[i];
          final int? given = result.answers[i];
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Ikibazo ${i + 1}',
                    style: TextStyle(color: AppColors.muted, fontSize: 13)),
                SizedBox(height: 6),
                if (q.sign != null || q.imagePath != null) ...<Widget>[
                  QuestionPicture(
                      type: q.sign,
                      imagePath: q.imagePath,
                      signSize: 72,
                      photoHeight: 150,
                      label: q.signLabel),
                  SizedBox(height: 8),
                ],
                Text(q.text,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        height: 1.4)),
                SizedBox(height: 10),
                _AnswerLine(
                  icon: Icons.cancel,
                  color: AppColors.error,
                  text: given == null
                      ? 'Ntiwasubije'
                      : 'Wasubije: ${q.options[given]}',
                ),
                SizedBox(height: 6),
                _AnswerLine(
                  icon: Icons.check_circle,
                  color: AppColors.success,
                  text: 'Igisubizo nyacyo: ${q.correctAnswer}',
                ),
                SizedBox(height: 10),
                Text(q.explanation,
                    style: TextStyle(color: AppColors.bodyText, height: 1.5)),
                QuestionCode(question: q),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine(
      {required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: color, size: 20),
        SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: TextStyle(color: color, fontWeight: FontWeight.w600))),
      ],
    );
  }
}
