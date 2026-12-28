import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../domain/entities/visitor.dart';

class VisitorAvatar extends StatelessWidget {
  const VisitorAvatar(this.visitor, {super.key, this.radius = 24});

  final Visitor visitor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final words = visitor.name.trim().split(RegExp(r'\s+'));
    final nameParts = words.where(
      (word) => !const {
        'dr',
        'mr',
        'mrs',
        'ms',
        'prof',
      }.contains(word.toLowerCase().replaceAll('.', '')),
    );
    final initials = nameParts
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    const palettes = [
      (Color(0xFFE1E8FF), Color(0xFF164372)),
      (Color(0xFFDDF5E9), Color(0xFF21583B)),
      (Color(0xFFDDF0FB), Color(0xFF164B6B)),
      (Color(0xFFF9E2EA), Color(0xFF7B2D4A)),
    ];
    final (background, ink) =
        palettes[visitor.id.codeUnits.reduce((a, b) => a + b) %
            palettes.length];
    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      foregroundColor: ink,
      child: Text(
        initials.isEmpty
            ? words.first.characters.first.toUpperCase()
            : initials,
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: radius * .7),
      ),
    );
  }
}

class VisitorCard extends StatelessWidget {
  const VisitorCard({super.key, required this.visitor, required this.onTap});

  final Visitor visitor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy').format(visitor.createdAt.toLocal());
    final country = Country.parse(visitor.countryCode).name;
    return Surface(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 700;
              return Row(
                children: [
                  VisitorAvatar(visitor),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visitor.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        _line(Icons.domain_outlined, visitor.organization),
                        if (visitor.priority == LeadPriority.high)
                          _line(Icons.star_outline, 'High priority'),
                        if (visitor.followUp == FollowUpStatus.pending)
                          _line(Icons.schedule_outlined, 'Follow-up pending'),
                        if (!wide) ...[
                          if (visitor.mobile.isNotEmpty)
                            _line(Icons.phone_outlined, visitor.mobile),
                          _line(Icons.language, country),
                          if (constraints.maxWidth < 340)
                            _line(Icons.calendar_today_outlined, date),
                        ],
                      ],
                    ),
                  ),
                  if (wide) ...[
                    Expanded(
                      flex: 3,
                      child: _line(
                        Icons.phone_outlined,
                        visitor.mobile.isEmpty ? '—' : visitor.mobile,
                      ),
                    ),
                    Expanded(flex: 2, child: _line(Icons.language, country)),
                  ],
                  if (constraints.maxWidth >= 340) ...[
                    const SizedBox(width: 8),
                    Text(
                      date,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right,
                    color: AppTheme.blue,
                    size: 21,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String value) => Padding(
    padding: const EdgeInsets.only(top: 3),
    child: Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.blue),
        const SizedBox(width: 6),
        Flexible(
          child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );
}
