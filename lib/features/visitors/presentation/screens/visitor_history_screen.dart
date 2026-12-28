import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../domain/entities/visitor.dart';
import '../providers/visitor_provider.dart';
import '../widgets/visitor_card.dart';

class VisitorHistoryScreen extends ConsumerStatefulWidget {
  const VisitorHistoryScreen({super.key});

  @override
  ConsumerState<VisitorHistoryScreen> createState() =>
      _VisitorHistoryScreenState();
}

class _VisitorHistoryScreenState extends ConsumerState<VisitorHistoryScreen> {
  final _search = TextEditingController();
  String? _country;
  DateTimeRange? _dates;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Visitor visitor) {
    final query = _search.text.trim().toLowerCase();
    final digits = query.replaceAll(RegExp(r'\D'), '');
    final searchMatches =
        visitor.name.toLowerCase().contains(query) ||
        visitor.organization.toLowerCase().contains(query) ||
        (digits.isNotEmpty &&
            RegExp(r'^[+0-9().\s-]+$').hasMatch(query) &&
            visitor.mobile.replaceAll(RegExp(r'\D'), '').contains(digits));
    if (!searchMatches ||
        (_country != null && _country != visitor.countryCode)) {
      return false;
    }
    final dates = _dates;
    if (dates == null) return true;
    final day = DateUtils.dateOnly(visitor.createdAt.toLocal());
    return !day.isBefore(dates.start) && !day.isAfter(dates.end);
  }

  Future<void> _filter(List<Visitor> visitors) async {
    final countries =
        visitors.map((visitor) => visitor.countryCode).toSet().toList()..sort(
          (a, b) => Country.parse(a).name.compareTo(Country.parse(b).name),
        );
    final result = await showDialog<(String?, DateTimeRange?)>(
      context: context,
      builder: (context) =>
          _FilterDialog(countries: countries, country: _country, dates: _dates),
    );
    if (!mounted || result == null) return;
    setState(() {
      final (country, dates) = result;
      _country = country;
      _dates = dates;
    });
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(visitorsProvider);
    final leadFilter = ref.watch(leadFilterProvider);
    return history.when(
      loading: () => const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading visitors'),
      ),
      error: (error, stack) => Center(
        child: Surface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load visitor history.'),
              TextButton(
                onPressed: () => ref.invalidate(visitorsProvider),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
      data: (visitors) {
        final now = DateTime.now();
        final matches = visitors.where((visitor) {
          final matchesLead = switch (leadFilter) {
            LeadFilter.all => true,
            LeadFilter.today => registeredToday(visitor, now),
            LeadFilter.highPriority => visitor.priority == LeadPriority.high,
            LeadFilter.followUp => visitor.followUp == FollowUpStatus.pending,
          };
          return matchesLead && _matches(visitor);
        }).toList();
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverList.list(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SectionHeading(
                        'Visitor History',
                        'Total Leads: ${visitors.length}',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh history',
                      onPressed: history.isLoading
                          ? null
                          : () => ref.invalidate(visitorsProvider),
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (filter, label) in const [
                      (LeadFilter.all, 'All leads'),
                      (LeadFilter.today, 'Today'),
                      (LeadFilter.highPriority, 'High priority'),
                      (LeadFilter.followUp, 'Follow-ups pending'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: leadFilter == filter,
                        onSelected: (_) => ref
                            .read(leadFilterProvider.notifier)
                            .select(filter),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Search visitors',
                          hintText: 'Name, organization or mobile',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () => setState(_search.clear),
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () => _filter(visitors),
                      tooltip: 'Filter visitors',
                      style: IconButton.styleFrom(
                        fixedSize: const Size(54, 54),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppTheme.radius,
                        ),
                      ),
                      icon: const Icon(Icons.filter_alt_outlined),
                    ),
                  ],
                ),
                if (_country != null || _dates != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (_country != null)
                        InputChip(
                          label: Text(Country.parse(_country!).name),
                          onDeleted: () => setState(() => _country = null),
                        ),
                      if (_dates != null)
                        InputChip(
                          label: Text(_dateLabel(_dates!)),
                          onDeleted: () => setState(() => _dates = null),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
              ],
            ),
            if (matches.isEmpty)
              SliverToBoxAdapter(
                child: Surface(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.search_off,
                        size: 32,
                        color: AppTheme.muted,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        visitors.isEmpty
                            ? 'No visitors registered yet.'
                            : 'No matching visitors.',
                      ),
                      if (visitors.isEmpty)
                        TextButton(
                          onPressed: () => context.go('/add'),
                          child: const Text('Add a visitor'),
                        )
                      else
                        TextButton(
                          onPressed: () {
                            ref
                                .read(leadFilterProvider.notifier)
                                .select(LeadFilter.all);
                            setState(() {
                              _search.clear();
                              _country = null;
                              _dates = null;
                            });
                          },
                          child: const Text('Clear search and filters'),
                        ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 24),
                sliver: SliverList.separated(
                  itemCount: matches.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final visitor = matches[index];
                    return VisitorCard(
                      visitor: visitor,
                      onTap: () => context.go('/history/${visitor.id}'),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

String _dateLabel(DateTimeRange dates) {
  final format = DateFormat('d MMM yyyy');
  return '${format.format(dates.start)} – ${format.format(dates.end)}';
}

class _FilterDialog extends StatefulWidget {
  const _FilterDialog({required this.countries, this.country, this.dates});

  final List<String> countries;
  final String? country;
  final DateTimeRange? dates;

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late String _country = widget.country ?? '';
  late DateTimeRange? _dates = widget.dates;

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: _dates,
    );
    if (mounted && selected != null) setState(() => _dates = selected);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Filter visitors'),
    scrollable: true,
    content: SizedBox(
      width: 340,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey(_country),
            isExpanded: true,
            initialValue: _country,
            decoration: const InputDecoration(labelText: 'Country'),
            items: [
              const DropdownMenuItem(value: '', child: Text('All countries')),
              for (final code in {
                ...widget.countries,
                if (_country.isNotEmpty) _country,
              })
                DropdownMenuItem(
                  value: code,
                  child: Text(
                    Country.parse(code).name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _country = value ?? ''),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDates,
            icon: const Icon(Icons.date_range_outlined),
            label: Text(
              _dates == null
                  ? 'Choose registration dates'
                  : _dateLabel(_dates!),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => setState(() {
          _country = '';
          _dates = null;
        }),
        child: const Text('Reset'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, (
          _country.isEmpty ? null : _country,
          _dates,
        )),
        child: const Text('Apply'),
      ),
    ],
  );
}
