import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/time/israel_time.dart';
import '../admin_language.dart';

/// One business page's statistics, for the client (2 Oct): views by day,
/// week or month, and the clicks on each of its buttons.
///
/// Read through `business_stats` and `business_stats_totals` (migration
/// 00048), which only an administrator may call. Counting began when 00048
/// went live; there is nothing from before.
Future<void> showBusinessStats(BuildContext context, String businessId, String name) {
  return showDialog<void>(
    context: context,
    builder: (_) => Directionality(
      textDirection: adminDir,
      child: _BusinessStatsDialog(businessId: businessId, name: name),
    ),
  );
}

enum _Bucket { day, week, month }

/// What the events are called, in the panel's language, in the order shown.
/// An impression is the business's card seen in a list (00097), a count with
/// no visitors behind it; the rest from 'order' on are 00097's too.
Map<String, String> get _kinds => {
  'view': tr('צפיות', 'Views'),
  'call': tr('חיוג', 'Calls'),
  'website': tr('אתר', 'Website'),
  'whatsapp': 'WhatsApp',
  'directions': tr('ניווט', 'Directions'),
  'share': tr('שיתוף', 'Shares'),
  'instagram': 'Instagram',
  'impression': tr('הופעות ברשימות', 'Shown in lists'),
  'order': tr('הזמנות', 'Orders'),
  'menu': tr('תפריט', 'Menu'),
  'reserve': tr('הזמנת מקום', 'Reservations'),
  'deal': tr('מבצעים', 'Deals'),
  'facebook': 'Facebook',
  'email': tr('מייל', 'Email'),
};

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Before the migration runs the functions do not exist; say so rather than
/// show a database error.
String _errorText(Object? e) {
  final s = '$e';
  if (s.contains('business_stats') || s.contains('PGRST202') || s.contains('404')) {
    return tr(
      'הסטטיסטיקות יופעלו עם עדכון מסד הנתונים (00048).',
      'Statistics are switched on with the database update (00048).',
    );
  }
  return tr('לא ניתן לטעון את הסטטיסטיקות.', 'The statistics could not be loaded.');
}

class _BusinessStatsDialog extends StatefulWidget {
  final String businessId;
  final String name;
  const _BusinessStatsDialog({required this.businessId, required this.name});

  @override
  State<_BusinessStatsDialog> createState() => _BusinessStatsDialogState();
}

class _BusinessStatsDialogState extends State<_BusinessStatsDialog> {
  _Bucket _bucket = _Bucket.day;
  late Future<_Stats> _stats = _load();

  /// The range each view covers: 30 days by day, 12 weeks by week, 12
  /// months by month — enough bars to read, few enough to fit.
  (DateTime, DateTime) get _range {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_bucket) {
      _Bucket.day => (today.subtract(const Duration(days: 29)), today),
      _Bucket.week => (today.subtract(Duration(days: 7 * 11 + today.weekday % 7)), today),
      _Bucket.month => (DateTime(today.year - 1, today.month + 1), today),
    };
  }

  Future<_Stats> _load() async {
    final (from, to) = _range;
    final client = SupabaseConfig.client;
    final rows = await client.rpc('business_stats', params: {
      'p_business': widget.businessId,
      'p_from': _date(from),
      'p_to': _date(to),
      'p_bucket': _bucket.name,
    });
    final totals = await client.rpc('business_stats_totals', params: {
      'p_business': widget.businessId,
      'p_from': _date(from),
      'p_to': _date(to),
    });
    return _Stats.from(
      List<Map<String, dynamic>>.from(rows as List),
      List<Map<String, dynamic>>.from(totals as List),
    );
  }

  void _setBucket(_Bucket b) => setState(() {
    _bucket = b;
    _stats = _load();
  });

  /// Every period of the range, oldest first — empty ones too, so the chart
  /// keeps its time axis: two busy days a month apart are not drawn side by
  /// side. Weeks start on Sunday and months on the 1st, as the database
  /// groups them.
  List<DateTime> get _allPeriods {
    final (from, to) = _range;
    DateTime start(DateTime d) => switch (_bucket) {
      _Bucket.day => DateTime(d.year, d.month, d.day),
      _Bucket.week => DateTime(d.year, d.month, d.day - d.weekday % 7),
      _Bucket.month => DateTime(d.year, d.month),
    };
    final out = <DateTime>[];
    for (var p = start(from); !p.isAfter(to);) {
      out.add(p);
      p = switch (_bucket) {
        _Bucket.day => DateTime(p.year, p.month, p.day + 1),
        _Bucket.week => DateTime(p.year, p.month, p.day + 7),
        _Bucket.month => DateTime(p.year, p.month + 1),
      };
    }
    return out;
  }

  /// "5.10" for a day or a week's Sunday, "10.2026" for a month.
  String _label(DateTime d) =>
      _bucket == _Bucket.month ? '${d.month}.${d.year}' : '${d.day}.${d.month}';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('סטטיסטיקות', 'Statistics'),
                          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.adminTextDark),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.name,
                          style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, color: AppColors.adminTextLight),
                        ),
                      ],
                    ),
                  ),
                  SegmentedButton<_Bucket>(
                    segments: [
                      ButtonSegment(value: _Bucket.day, label: Text(tr('יום', 'Day'))),
                      ButtonSegment(value: _Bucket.week, label: Text(tr('שבוע', 'Week'))),
                      ButtonSegment(value: _Bucket.month, label: Text(tr('חודש', 'Month'))),
                    ],
                    selected: {_bucket},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => _setBucket(s.first),
                  ),
                  const SizedBox(width: 8),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      switch (_bucket) {
                        _Bucket.day => tr('30 הימים האחרונים', 'The last 30 days'),
                        _Bucket.week => tr('12 השבועות האחרונים (מיום ראשון)', 'The last 12 weeks (from Sunday)'),
                        _Bucket.month => tr('12 החודשים האחרונים', 'The last 12 months'),
                      },
                      style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextLight),
                    ),
                  ),
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => Directionality(
                        textDirection: adminDir,
                        child: _MonthlyReportDialog(businessId: widget.businessId, name: widget.name),
                      ),
                    ),
                    child: Text(tr('דוח חודשי', 'Monthly report'), style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<_Stats>(
                  future: _stats,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) return _Message(_errorText(snap.error));
                    final stats = snap.data!;
                    if (stats.isEmpty) {
                      return _Message(tr(
                        'עוד לא נרשמו ביקורים בתקופה הזו. הספירה החלה עם העדכון של 00048.',
                        'No visits recorded in this period yet. Counting began with update 00048.',
                      ));
                    }
                    return ListView(
                      children: [
                        _totals(stats),
                        const SizedBox(height: 20),
                        SizedBox(height: 200, child: BarChart(_chart(stats))),
                        const SizedBox(height: 20),
                        _table(stats),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _totals(_Stats s) {
    final cards = <(String, String)>[
      (tr('צפיות', 'Views'), '${s.total('view')}'),
      (tr('מבקרים ייחודיים', 'Unique visitors'), '${s.visitors('view')}'),
      for (final k in _kinds.keys.skip(1))
        if (s.total(k) > 0) (_kinds[k]!, '${s.total(k)}'),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (label, value) in cards)
          Container(
            width: 150,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.adminCardBorder),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, color: AppColors.adminTextLight)),
                const SizedBox(height: 6),
                Text(value, style: TextStyle(fontFamily: AppFonts.inter, fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.adminTextDark)),
              ],
            ),
          ),
      ],
    );
  }

  BarChartData _chart(_Stats s) {
    final periods = _allPeriods;
    final top = periods.fold<int>(0, (m, p) => s.at(p, 'view') > m ? s.at(p, 'view') : m);
    final step = top <= 10 ? 2.0 : top <= 50 ? 10.0 : top <= 200 ? 50.0 : 100.0;
    return BarChartData(
      maxY: ((top / step).ceil() + 1) * step,
      barGroups: [
        for (final (i, p) in periods.indexed)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: s.at(p, 'view').toDouble(),
              color: AppColors.turquoise,
              width: periods.length > 20 ? 8 : 16,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
            ),
          ]),
      ],
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(),
        topTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            interval: step,
            getTitlesWidget: (v, _) => Text('${v.toInt()}', style: TextStyle(fontFamily: AppFonts.inter, fontSize: 11, color: AppColors.adminTextLight)),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            getTitlesWidget: (v, _) {
              final i = v.toInt();
              // Every bar labelled would crowd 30 days; every fifth reads.
              if (i < 0 || i >= periods.length || (periods.length > 14 && i % 5 != 0)) {
                return const SizedBox.shrink();
              }
              return Text(_label(periods[i]), style: TextStyle(fontFamily: AppFonts.inter, fontSize: 10, color: AppColors.adminTextLight));
            },
          ),
        ),
      ),
      gridData: const FlGridData(drawVerticalLine: false),
      borderData: FlBorderData(show: false),
    );
  }

  Widget _table(_Stats s) {
    final kinds = [for (final k in _kinds.keys.skip(1)) if (s.total(k) > 0) k];
    TextStyle head = TextStyle(fontFamily: AppFonts.rubik, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.adminTextMedium);
    TextStyle cell = TextStyle(fontFamily: AppFonts.inter, fontSize: 12, color: AppColors.adminTextDark);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 36,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 32,
        columns: [
          DataColumn(label: Text(tr('תקופה', 'Period'), style: head)),
          DataColumn(label: Text(tr('צפיות', 'Views'), style: head), numeric: true),
          DataColumn(label: Text(tr('מבקרים', 'Visitors'), style: head), numeric: true),
          for (final k in kinds) DataColumn(label: Text(_kinds[k]!, style: head), numeric: true),
        ],
        rows: [
          for (final p in s.periods.reversed)
            DataRow(cells: [
              DataCell(Text(_label(p), style: cell)),
              DataCell(Text('${s.at(p, 'view')}', style: cell)),
              DataCell(Text('${s.visitorsAt(p)}', style: cell)),
              for (final k in kinds) DataCell(Text('${s.at(p, k)}', style: cell)),
            ]),
        ],
      ),
    );
  }
}

/// One calendar month in plain sentences, for the client to send to the
/// business: only what happened, and clicks called clicks — a press on
/// "call" is not known to have become a call.
class _MonthlyReportDialog extends StatefulWidget {
  final String businessId;
  final String name;
  const _MonthlyReportDialog({required this.businessId, required this.name});

  @override
  State<_MonthlyReportDialog> createState() => _MonthlyReportDialogState();
}

class _MonthlyReportDialogState extends State<_MonthlyReportDialog> {
  /// This month and the twelve before it, on Israel's calendar.
  late final List<DateTime> _months = [
    for (var i = 0; i <= 12; i++) DateTime(israelNow().year, israelNow().month - i),
  ];
  late DateTime _month = _months.first;
  late Future<String?> _report = _load(_month);

  static const _he = ['ינואר', 'פברואר', 'מרץ', 'אפריל', 'מאי', 'יוני', 'יולי', 'אוגוסט', 'ספטמבר', 'אוקטובר', 'נובמבר', 'דצמבר'];
  static const _en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  static String _name(DateTime m) => '${tr(_he[m.month - 1], _en[m.month - 1])} ${m.year}';

  /// The month's report, or null when nothing was recorded in it.
  Future<String?> _load(DateTime month) async {
    final rows = await SupabaseConfig.client.rpc('business_stats_totals', params: {
      'p_business': widget.businessId,
      'p_from': _date(month),
      'p_to': _date(DateTime(month.year, month.month + 1, 0)),
    });
    final stats = _Stats.from(const [], List<Map<String, dynamic>>.from(rows as List));
    final (posts, meToo) = await _recommendations(month);
    return stats.isEmpty && posts == 0 ? null : _write(month, stats, posts, meToo);
  }

  /// The residents' recommendations approved in the month and their "me too"
  /// (00098). Zero when they cannot be read, so the report still comes out.
  Future<(int, int)> _recommendations(DateTime month) async {
    try {
      final rows = await SupabaseConfig.client
          .from('posts')
          .select('me_too_count')
          .eq('business_id', widget.businessId)
          .eq('status', 'approved')
          .gte('approved_at', israelToStored(month))
          .lt('approved_at', israelToStored(DateTime(month.year, month.month + 1)));
      return (rows.length, rows.fold<int>(0, (sum, r) => sum + ((r['me_too_count'] as num?)?.toInt() ?? 0)));
    } catch (e) {
      debugPrint('Monthly report, recommendations: $e');
      return (0, 0);
    }
  }

  String _write(DateTime month, _Stats s, int posts, int meToo) {
    // "1 times" reads as a machine's; Hebrew has its own word for once.
    String times(int n) => n == 1 ? tr('פעם אחת', 'once') : tr('$n פעמים', '$n times');
    String clicks(int n) => n == 1 ? tr('לחיצה אחת', '1 click') : tr('$n לחיצות', '$n clicks');

    String line(String kind, int n) => switch (kind) {
      'view' => tr('עמוד העסק נצפה ${times(n)}', 'The business page was viewed ${times(n)}') +
          (s.visitors('view') > 1 ? tr(', על ידי ${s.visitors('view')} מבקרים שונים.', ', by ${s.visitors('view')} different visitors.') : '.'),
      'impression' => tr('העסק הופיע ברשימות ${times(n)}.', 'The business was shown in lists ${times(n)}.'),
      'call' => tr('${clicks(n)} על כפתור החיוג.', '${clicks(n)} on the call button.'),
      'whatsapp' => tr('${clicks(n)} על WhatsApp.', '${clicks(n)} on WhatsApp.'),
      'directions' => tr('${clicks(n)} על ניווט לעסק.', '${clicks(n)} on directions.'),
      'website' => tr('${clicks(n)} על הקישור לאתר העסק.', '${clicks(n)} on the link to the business website.'),
      'order' => tr('${clicks(n)} על כפתור ההזמנה.', '${clicks(n)} on the order button.'),
      'menu' => tr('${clicks(n)} על התפריט.', '${clicks(n)} on the menu.'),
      'reserve' => tr('${clicks(n)} על הזמנת מקום.', '${clicks(n)} on reserving a table.'),
      'deal' => tr('${clicks(n)} על מבצעים.', '${clicks(n)} on deals.'),
      'share' => tr('${clicks(n)} על שיתוף.', '${clicks(n)} on share.'),
      'email' => tr('${clicks(n)} על המייל.', '${clicks(n)} on email.'),
      _ => tr('${clicks(n)} על ${_kinds[kind]}.', '${clicks(n)} on ${_kinds[kind]}.'),
    };

    final now = israelNow();
    final running = month.year == now.year && month.month == now.month;
    return [
      '${widget.name} — ${_name(month)}'
          '${running ? tr(' (עד ${now.day}.${now.month})', ' (up to ${now.day}.${now.month})') : ''}',
      '',
      for (final kind in const [
        'impression', 'view', 'call', 'whatsapp', 'directions', 'website', 'order', 'menu',
        'reserve', 'deal', 'share', 'instagram', 'facebook', 'email',
      ])
        if (s.total(kind) > 0) line(kind, s.total(kind)),
      if (posts == 1) tr('המלצה אחת חדשה של תושבים.', '1 new recommendation from residents.'),
      if (posts > 1) tr('$posts המלצות חדשות של תושבים.', '$posts new recommendations from residents.'),
      if (meToo > 0) tr('"גם אני" על ההמלצות האלה: $meToo.', '"Me too" on these recommendations: $meToo.'),
    ].join('\n');
  }

  Future<void> _copy(String text) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(tr('הטקסט הועתק', 'The text was copied'))));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(
        tr('דוח חודשי', 'Monthly report'),
        style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.adminTextDark),
      ),
      content: SizedBox(
        width: 460,
        child: FutureBuilder<String?>(
          future: _report,
          builder: (context, snap) {
            final done = snap.connectionState == ConnectionState.done;
            final text = done ? snap.data : null;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButton<DateTime>(
                  value: _month,
                  isExpanded: true,
                  items: [
                    for (final m in _months)
                      DropdownMenuItem(value: m, child: Text(_name(m), style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14))),
                  ],
                  onChanged: (m) {
                    if (m == null) return;
                    final report = _load(m);
                    setState(() {
                      _month = m;
                      _report = report;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (!done)
                  const Center(child: CircularProgressIndicator())
                else if (snap.hasError)
                  _Message(_errorText(snap.error))
                else if (text == null)
                  _Message(tr('לא נרשמה פעילות בחודש הזה.', 'Nothing was recorded in this month.'))
                else
                  Flexible(
                    child: SingleChildScrollView(
                      child: SelectableText(
                        text,
                        style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14, height: 1.7, color: AppColors.adminTextDark),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('סגירה', 'Close'))),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: text == null ? null : () => _copy(text),
                      child: Text(tr('העתקת הטקסט', 'Copy text')),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message(this.text);

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14, color: AppColors.adminTextMedium)),
    ),
  );
}

/// The rows the functions return, arranged for the window.
class _Stats {
  /// period → kind → (total, visitors)
  final Map<DateTime, Map<String, (int, int)>> _byPeriod;
  final Map<String, (int, int)> _totals;

  _Stats._(this._byPeriod, this._totals);

  factory _Stats.from(List<Map<String, dynamic>> rows, List<Map<String, dynamic>> totals) {
    final byPeriod = <DateTime, Map<String, (int, int)>>{};
    for (final r in rows) {
      final p = _day(DateTime.parse(r['period'] as String));
      byPeriod.putIfAbsent(p, () => {})[r['kind'] as String] =
          ((r['total'] as num).toInt(), (r['visitors'] as num).toInt());
    }
    return _Stats._(byPeriod, {
      for (final t in totals)
        t['kind'] as String: ((t['total'] as num).toInt(), (t['visitors'] as num).toInt()),
    });
  }

  bool get isEmpty => _totals.isEmpty;

  /// The periods with anything recorded, oldest first.
  List<DateTime> get periods => _byPeriod.keys.toList()..sort();

  int total(String kind) => _totals[kind]?.$1 ?? 0;
  int visitors(String kind) => _totals[kind]?.$2 ?? 0;
  int at(DateTime p, String kind) => _byPeriod[_day(p)]?[kind]?.$1 ?? 0;
  int visitorsAt(DateTime p) => _byPeriod[_day(p)]?['view']?.$2 ?? 0;

  /// The database sends dates without a time; the chart's periods are local
  /// midnights — the same day either way.
  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
}
