import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/workers/domain/worker.dart';

// ─── Tokens ────────────────────────────────────────────────────────────────
const _bg   = Color(0xFFF1F3F8);
const _ink  = Color(0xFF0D0F1A);
const _sub  = Color(0xFF8890A6);
const _line = Color(0xFFE8EAF0);
const Color _white = Colors.white;

const _indigo  = Color(0xFF4361EE);
const _violet  = Color(0xFF7C3AED);
const _teal    = Color(0xFF0891B2);
const _emerald = Color(0xFF10B981);
const _amber   = Color(0xFFF59E0B);
const _rose    = Color(0xFFEF4444);

// ─── Providers ─────────────────────────────────────────────────────────────
final _periodProvider = StateProvider<_Period>((ref) => _Period.month);

enum _Period { week, month, quarter, all }

extension _PeriodX on _Period {
  String get label {
    switch (this) {
      case _Period.week:    return 'هذا الأسبوع';
      case _Period.month:   return 'هذا الشهر';
      case _Period.quarter: return '3 أشهر';
      case _Period.all:     return 'كل الوقت';
    }
  }

  (String?, String?) get range {
    final now   = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    switch (this) {
      case _Period.week:
        final start = now.subtract(Duration(days: now.weekday - 1));
        return (start.toIso8601String().substring(0, 10), today);
      case _Period.month:
        return ('${now.year}-${now.month.toString().padLeft(2, '0')}-01', today);
      case _Period.quarter:
        return (now.subtract(const Duration(days: 90)).toIso8601String().substring(0, 10), today);
      case _Period.all:
        return (null, null);
    }
  }
}

final _summaryProv = FutureProvider.autoDispose<FinancialSummary>((ref) async {
  final (start, end) = ref.watch(_periodProvider).range;
  final labor    = await ref.read(trackingDaoProvider)
      .getFinancialStats(startDate: start, endDate: end, workshopId: 'all');
  final business = await ref.read(workshopsDaoProvider)
      .getGlobalFinancialSummary(startDate: start, endDate: end, workshopId: 'all');
  return FinancialSummary(
    totalWages:     labor['total_wages']        ?? 0,
    totalAdvances:  labor['total_advances']     ?? 0,
    totalMaterials: business['total_materials'] ?? 0,
    totalPayments:  business['total_payments']  ?? 0,
  );
});

final _workshopsProv = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.read(workshopsDaoProvider).getPerWorkshopProfitList();
});

final _workersProv = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final workers = ref.watch(workersListProvider).value ?? [];
  final dao     = ref.read(trackingDaoProvider);
  final out     = <Map<String, dynamic>>[];
  for (final w in workers) {
    final raw = await dao.getWorkerCareerStats(w.id);
    out.add({
      'worker':          w,
      'total_days':      (raw['total_days']      as num).toDouble(),
      'total_wages':     (raw['total_wages']      as num).toDouble(),
      'total_advances':  (raw['total_advances']   as num).toDouble(),
      'net_balance':     (raw['net_balance']       as num).toDouble(),
      'attendance_rate': (raw['attendance_rate']   as num).toDouble(),
    });
  }
  out.sort((a, b) => (b['total_wages'] as double).compareTo(a['total_wages'] as double));
  return out;
});

// ─── Screen ─────────────────────────────────────────────────────────────────
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(children: [
          _AppBar(tab: _tab),
          Expanded(
            child: TabBarView(
              controller: _tab,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                _SummaryTab(),
                _WorkshopsTab(),
                _WorkersTab(),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── App bar ────────────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  final TabController tab;
  const _AppBar({required this.tab});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: _white,
      child: Column(
        children: [
          SizedBox(height: top),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
            child: Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_indigo, _violet],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.analytics_rounded, color: _white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('التقارير المالية',
                          style: GoogleFonts.tajawal(
                              fontSize: 20, fontWeight: FontWeight.w900, color: _ink)),
                      Text('ملخص مالي شامل لمشاريعك',
                          style: GoogleFonts.tajawal(
                              fontSize: 11, fontWeight: FontWeight.w500, color: _sub)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TabBar(
            controller: tab,
            isScrollable: false,
            labelColor: _indigo,
            unselectedLabelColor: _sub,
            indicatorColor: _indigo,
            indicatorSize: TabBarIndicatorSize.label,
            indicatorWeight: 3,
            dividerColor: _line,
            labelStyle: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800),
            unselectedLabelStyle: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w600),
            tabs: const [
              Tab(text: 'الملخص'),
              Tab(text: 'الشانتيات'),
              Tab(text: 'الخدامة'),
            ],
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 1 — SUMMARY
// ══════════════════════════════════════════════════════════════════════════════
class _SummaryTab extends ConsumerWidget {
  const _SummaryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryA   = ref.watch(_summaryProv);
    final workshopsA = ref.watch(_workshopsProv);
    final period     = ref.watch(_periodProvider);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _PeriodRow(
                selected: period,
                onSelect: (p) {
                  HapticFeedback.selectionClick();
                  ref.read(_periodProvider.notifier).state = p;
                },
              ),
              const SizedBox(height: 20),

              summaryA.when(
                loading: () => const _Shimmer(height: 200),
                error: (e, _) => _ErrCard(err: e.toString()),
                data: (s) => _KpiGrid(s: s),
              ),
              const SizedBox(height: 24),

              _Label(icon: Icons.bar_chart_rounded, text: 'مقارنة مالية'),
              const SizedBox(height: 12),
              summaryA.when(
                loading: () => const _Shimmer(height: 220),
                error: (_, __) => const SizedBox.shrink(),
                data: (s) => _BarChartCard(s: s),
              ),
              const SizedBox(height: 24),

              _Label(icon: Icons.emoji_events_rounded, text: 'أحسن الشانتيات ربحاً'),
              const SizedBox(height: 12),
              workshopsA.when(
                loading: () => const _Shimmer(height: 160),
                error: (e, _) => _ErrCard(err: e.toString()),
                data: (list) => _TopList(list: list),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

// Period chips
class _PeriodRow extends StatelessWidget {
  final _Period selected;
  final ValueChanged<_Period> onSelect;
  const _PeriodRow({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _Period.values.map((p) {
          final on = p == selected;
          return GestureDetector(
            onTap: () => onSelect(p),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: on ? _indigo : _white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: on ? _indigo : _line, width: 1.5),
              ),
              child: Text(p.label,
                  style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: on ? _white : _sub)),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// KPI Grid
class _KpiGrid extends StatelessWidget {
  final FinancialSummary s;
  const _KpiGrid({required this.s});

  @override
  Widget build(BuildContext context) {
    final items = [
      (label: 'دخل العملاء',    value: s.totalIncome,     icon: Icons.arrow_downward_rounded,          gradient: [const Color(0xFF4361EE), const Color(0xFF7C3AED)]),
      (label: 'إجمالي الأجور',  value: s.totalWages,      icon: Icons.groups_rounded,                   gradient: [const Color(0xFF0891B2), const Color(0xFF06B6D4)]),
      (label: 'مصاريف المواد',  value: s.totalMaterials,  icon: Icons.inventory_2_rounded,              gradient: [const Color(0xFFF59E0B), const Color(0xFFD97706)]),
      (label: 'الرصيد الصافي',  value: s.netBalance,      icon: Icons.account_balance_wallet_rounded,
        gradient: s.netBalance >= 0
            ? [const Color(0xFF10B981), const Color(0xFF059669)]
            : [const Color(0xFFEF4444), const Color(0xFFDC2626)]),
    ];

    return Column(children: [
      Row(children: [
        Expanded(child: _KpiCard(item: items[0], delay: 0)),
        const SizedBox(width: 12),
        Expanded(child: _KpiCard(item: items[1], delay: 80)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _KpiCard(item: items[2], delay: 160)),
        const SizedBox(width: 12),
        Expanded(child: _KpiCard(item: items[3], delay: 240)),
      ]),
    ]);
  }
}

class _KpiCard extends StatefulWidget {
  final ({String label, double value, IconData icon, List<Color> gradient}) item;
  final int delay;
  const _KpiCard({required this.item, required this.delay});
  @override
  State<_KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<_KpiCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void didUpdateWidget(_KpiCard old) {
    super.didUpdateWidget(old);
    if (old.item.value != widget.item.value) _ctrl.forward(from: 0);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, child) {
        final v = widget.item.value * _anim.value;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: widget.item.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: widget.item.gradient.first.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                  color: _white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(widget.item.icon, color: _white, size: 18),
            ),
            const SizedBox(height: 14),
            Text('${v.abs().toStringAsFixed(0)} د',
                style: GoogleFonts.tajawal(
                    fontSize: 19, fontWeight: FontWeight.w900, color: _white, height: 1)),
            const SizedBox(height: 4),
            Text(widget.item.label,
                style: GoogleFonts.tajawal(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: _white.withValues(alpha: 0.70))),
          ]),
        );
      },
    );
  }
}

// Bar chart card
class _BarChartCard extends StatelessWidget {
  final FinancialSummary s;
  const _BarChartCard({required this.s});

  @override
  Widget build(BuildContext context) {
    final vals = [s.totalIncome, s.totalWages, s.totalMaterials, s.totalAdvances];
    final maxY = (vals.reduce(math.max) * 1.3).clamp(1.0, double.infinity);
    const colors = [_indigo, _teal, _amber, _violet];
    const labels = ['دخل', 'أجور', 'مواد', 'تسبيق'];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
          spacing: 14, runSpacing: 6,
          children: List.generate(4, (i) => _Leg(color: colors[i], label: labels[i])),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 175,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              minY: 0,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (_) => FlLine(color: _line, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (x, _) {
                      if (x.toInt() < labels.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(labels[x.toInt()],
                              style: GoogleFonts.tajawal(
                                  fontSize: 11, fontWeight: FontWeight.w600, color: _sub)),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              barGroups: List.generate(4, (i) => BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: vals[i] <= 0 ? 0 : vals[i],
                    color: colors[i],
                    width: 28,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  ),
                ],
              )),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => _ink,
                  getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                    '${rod.toY.toStringAsFixed(0)} د',
                    GoogleFonts.tajawal(color: _white, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ),
            ),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
          ),
        ),
      ]),
    );
  }
}

class _Leg extends StatelessWidget {
  final Color color; final String label;
  const _Leg({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 9, height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 5),
      Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _sub)),
    ]);
  }
}

// Top workshops list
class _TopList extends StatelessWidget {
  final List<Map<String, dynamic>> list;
  const _TopList({required this.list});

  @override
  Widget build(BuildContext context) {
    if (list.isEmpty) return _Empty(icon: Icons.store_mall_directory_outlined, label: 'ماكاين حتى بيانات دابا');
    final sorted = [...list]
      ..sort((a, b) => (b['liquid_balance'] as double).compareTo(a['liquid_balance'] as double));
    const medals = ['🥇', '🥈', '🥉'];
    return Column(
      children: sorted.take(3).toList().asMap().entries.map((e) {
        final d       = e.value;
        final balance = d['liquid_balance'] as double;
        final payments = d['total_payments'] as double;
        final isPos   = balance >= 0;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: _white, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line)),
          child: Row(children: [
            Text(medals[e.key], style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d['title'] as String,
                  style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: _ink),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              if (payments > 0) ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: isPos ? math.min(1.0, balance / payments) : 0.0,
                  minHeight: 5,
                  backgroundColor: _line,
                  valueColor: AlwaysStoppedAnimation(isPos ? _emerald : _rose),
                ),
              ),
            ])),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${balance.abs().toStringAsFixed(0)} د',
                  style: GoogleFonts.tajawal(
                      fontSize: 15, fontWeight: FontWeight.w900,
                      color: isPos ? _emerald : _rose)),
              Text(isPos ? 'ربح' : 'خسارة',
                  style: GoogleFonts.tajawal(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: isPos ? _emerald : _rose)),
            ]),
          ]),
        );
      }).toList(),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 2 — WORKSHOPS
// ══════════════════════════════════════════════════════════════════════════════
class _WorkshopsTab extends ConsumerWidget {
  const _WorkshopsTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(_workshopsProv).when(
      loading: () => const Center(child: CircularProgressIndicator(color: _indigo)),
      error: (e, _) => Center(child: _ErrCard(err: e.toString())),
      data: (list) {
        if (list.isEmpty) return _Empty(icon: Icons.domain_outlined, label: 'مازال ماسجلنا حتى شانتي');
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _WsCard(data: list[i], index: i),
                  childCount: list.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WsCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final int index;
  const _WsCard({required this.data, required this.index});
  @override
  State<_WsCard> createState() => _WsCardState();
}

class _WsCardState extends State<_WsCard> with TickerProviderStateMixin {
  late final AnimationController _expandCtrl;
  late final AnimationController _entryCtrl;
  late final Animation<double> _expand;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _expandCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _entryCtrl  = AnimationController(vsync: this, duration: Duration(milliseconds: 350 + widget.index * 55));
    _expand = CurvedAnimation(parent: _expandCtrl, curve: Curves.easeOutCubic);
    _fade   = CurvedAnimation(parent: _entryCtrl,  curve: Curves.easeOut);
    _slide  = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    Future.delayed(Duration(milliseconds: widget.index * 55), () {
      if (mounted) _entryCtrl.forward();
    });
  }

  @override
  void dispose() {
    _expandCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d        = widget.data;
    final title    = d['title']          as String;
    final status   = d['status']         as String;
    final payments = d['total_payments'] as double;
    final wages    = d['total_wages']    as double;
    final expenses = d['total_expenses'] as double;
    final advances = d['total_advances'] as double;
    final balance  = d['liquid_balance'] as double;
    final isPos    = balance >= 0;

    final statusColor = status == 'active' ? _emerald : status == 'finished' ? _indigo : _amber;
    final statusLabel = status == 'active' ? 'نشط'    : status == 'finished' ? 'مكتمل'  : 'متوقف';

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _line),
            boxShadow: [BoxShadow(color: _ink.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(children: [
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _isOpen = !_isOpen);
                _isOpen ? _expandCtrl.forward() : _expandCtrl.reverse();
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.handyman_rounded, color: statusColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title,
                        style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: _ink),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(children: [
                      _Chip(label: statusLabel, color: statusColor),
                      const SizedBox(width: 8),
                      Text(
                        '${isPos ? '+' : '-'} ${balance.abs().toStringAsFixed(0)} د',
                        style: GoogleFonts.tajawal(
                            fontSize: 12, fontWeight: FontWeight.w700,
                            color: isPos ? _emerald : _rose),
                      ),
                    ]),
                  ])),
                  const SizedBox(width: 8),
                  RotationTransition(
                    turns: Tween(begin: 0.0, end: 0.5).animate(_expand),
                    child: const Icon(Icons.keyboard_arrow_down_rounded, color: _sub, size: 22),
                  ),
                ]),
              ),
            ),

            SizeTransition(
              sizeFactor: _expand,
              child: Column(children: [
                Container(height: 1, color: _line),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(children: [
                    Row(children: [
                      if (payments + wages + expenses + advances > 0)
                        SizedBox(
                          width: 100, height: 100,
                          child: _DonutChart(
                              payments: payments, wages: wages,
                              expenses: expenses, advances: advances),
                        ),
                      if (payments + wages + expenses + advances > 0)
                        const SizedBox(width: 16),
                      Expanded(child: Column(children: [
                        _BRow(icon: Icons.arrow_downward_rounded, label: 'دخل العميل',    value: payments, color: _indigo),
                        _BRow(icon: Icons.groups_rounded,         label: 'أجور الخدامة', value: wages,    color: _teal),
                        _BRow(icon: Icons.inventory_2_rounded,    label: 'المواد',        value: expenses, color: _amber),
                        _BRow(icon: Icons.payments_rounded,       label: 'التسبيقات',    value: advances, color: _violet),
                      ])),
                    ]),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: isPos ? _emerald.withValues(alpha: 0.07) : _rose.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        Icon(isPos ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                            color: isPos ? _emerald : _rose, size: 18),
                        const SizedBox(width: 10),
                        Expanded(child: Text('الرصيد الصافي',
                            style: GoogleFonts.tajawal(
                                fontSize: 13, fontWeight: FontWeight.w800,
                                color: isPos ? _emerald : _rose))),
                        Text('${balance.abs().toStringAsFixed(0)} د',
                            style: GoogleFonts.tajawal(
                                fontSize: 16, fontWeight: FontWeight.w900,
                                color: isPos ? _emerald : _rose)),
                      ]),
                    ),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _DonutChart extends StatelessWidget {
  final double payments, wages, expenses, advances;
  const _DonutChart({required this.payments, required this.wages,
    required this.expenses, required this.advances});

  @override
  Widget build(BuildContext context) {
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 26,
        sections: [
          if (payments > 0) PieChartSectionData(value: payments, color: _indigo, radius: 18, showTitle: false),
          if (wages    > 0) PieChartSectionData(value: wages,    color: _teal,   radius: 18, showTitle: false),
          if (expenses > 0) PieChartSectionData(value: expenses, color: _amber,  radius: 18, showTitle: false),
          if (advances > 0) PieChartSectionData(value: advances, color: _violet, radius: 18, showTitle: false),
        ],
      ),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
    );
  }
}

class _BRow extends StatelessWidget {
  final IconData icon; final String label; final double value; final Color color;
  const _BRow({required this.icon, required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Container(width: 26, height: 26,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(7)),
            child: Icon(icon, color: color, size: 13)),
        const SizedBox(width: 8),
        Expanded(child: Text(label,
            style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w600, color: _sub))),
        Text('${value.toStringAsFixed(0)} د',
            style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: _ink)),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 3 — WORKERS
// ══════════════════════════════════════════════════════════════════════════════
class _WorkersTab extends ConsumerWidget {
  const _WorkersTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(_workersProv).when(
      loading: () => const Center(child: CircularProgressIndicator(color: _indigo)),
      error: (e, _) => Center(child: _ErrCard(err: e.toString())),
      data: (list) {
        if (list.isEmpty) return _Empty(icon: Icons.groups_outlined, label: 'مازال ماسجلنا حتى خدام');
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _WorkerCard(data: list[i], index: i),
                  childCount: list.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WorkerCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final int index;
  const _WorkerCard({required this.data, required this.index});
  @override
  State<_WorkerCard> createState() => _WorkerCardState();
}

class _WorkerCardState extends State<_WorkerCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>   _fade;
  late final Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: Duration(milliseconds: 380 + widget.index * 55));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.20), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final worker        = widget.data['worker']         as Worker;
    final totalDays     = widget.data['total_days']      as double;
    final totalWages    = widget.data['total_wages']     as double;
    final totalAdvances = widget.data['total_advances']  as double;
    final netBalance    = widget.data['net_balance']     as double;
    final rate          = widget.data['attendance_rate'] as double;
    final isPos         = netBalance >= 0;

    const avatarPalette = [_indigo, _violet, _emerald, _amber, _rose, _teal];
    final avatarColor = avatarPalette[worker.id.hashCode.abs() % avatarPalette.length];
    final rateColor   = rate >= 80 ? _emerald : rate >= 50 ? _amber : _rose;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _line),
            boxShadow: [BoxShadow(color: _ink.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(children: [
            Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: avatarColor, shape: BoxShape.circle),
                child: Center(child: Text(
                  worker.name.isNotEmpty ? worker.name[0] : '؟',
                  style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: _white),
                )),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(worker.name,
                    style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 2),
                Text('${totalDays.toStringAsFixed(1)} يوم خدمة',
                    style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _sub)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isPos ? _emerald.withValues(alpha: 0.09) : _rose.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Text('${netBalance.abs().toStringAsFixed(0)} د',
                      style: GoogleFonts.tajawal(
                          fontSize: 14, fontWeight: FontWeight.w900,
                          color: isPos ? _emerald : _rose)),
                  Text(isPos ? 'مستحق' : 'تجاوز',
                      style: GoogleFonts.tajawal(
                          fontSize: 9, fontWeight: FontWeight.w700,
                          color: isPos ? _emerald : _rose)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Text('الحضور',
                  style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: _sub)),
              const SizedBox(width: 8),
              Expanded(child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: rate / 100,
                  minHeight: 5,
                  backgroundColor: _line,
                  valueColor: AlwaysStoppedAnimation(rateColor),
                ),
              )),
              const SizedBox(width: 8),
              Text('${rate.toStringAsFixed(0)}%',
                  style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w800, color: rateColor)),
            ]),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(12)),
              child: IntrinsicHeight(child: Row(children: [
                _MiniStat(label: 'الأجرة الكلية', value: '${totalWages.toStringAsFixed(0)} د',    color: _indigo),
                VerticalDivider(color: _line, width: 1, thickness: 1, indent: 6, endIndent: 6),
                _MiniStat(label: 'التسبيقات',     value: '${totalAdvances.toStringAsFixed(0)} د', color: _violet),
                VerticalDivider(color: _line, width: 1, thickness: 1, indent: 6, endIndent: 6),
                _MiniStat(label: 'أيام الخدمة',   value: totalDays.toStringAsFixed(1),             color: _emerald),
              ])),
            ),
          ]),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value; final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(value, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
      const SizedBox(height: 2),
      Text(label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: _sub)),
    ]));
  }
}

// ─── Shared helpers ──────────────────────────────────────────────────────────
class _Label extends StatelessWidget {
  final IconData icon; final String text;
  const _Label({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 32, height: 32,
        decoration: BoxDecoration(color: _indigo.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: _indigo, size: 16)),
    const SizedBox(width: 10),
    Text(text, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
  ]);
}

class _Chip extends StatelessWidget {
  final String label; final Color color;
  const _Chip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(7)),
    child: Text(label,
        style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
  );
}

class _Shimmer extends StatelessWidget {
  final double height;
  const _Shimmer({required this.height});
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
        color: _line.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(18)),
  );
}

class _ErrCard extends StatelessWidget {
  final String err;
  const _ErrCard({required this.err});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
        color: _rose.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _rose.withValues(alpha: 0.2))),
    child: Row(children: [
      const Icon(Icons.error_outline_rounded, color: _rose, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(err,
          style: GoogleFonts.tajawal(fontSize: 12, color: _rose, fontWeight: FontWeight.w600))),
    ]),
  );
}

class _Empty extends StatelessWidget {
  final IconData icon; final String label;
  const _Empty({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Container(width: 72, height: 72,
        decoration: BoxDecoration(color: _indigo.withValues(alpha: 0.06), shape: BoxShape.circle),
        child: Icon(icon, size: 32, color: _indigo.withValues(alpha: 0.35))),
    const SizedBox(height: 14),
    Text(label, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w700, color: _sub)),
  ]));
}
