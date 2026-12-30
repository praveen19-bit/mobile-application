import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';
import '../models/transfer_case.dart';
import 'cockpit_card.dart';

class CaseLifecycleTimeline extends StatelessWidget {
  const CaseLifecycleTimeline({
    super.key,
    required this.currentStatus,
    required this.events,
  });

  final TransferCaseStatus currentStatus;
  final List<TransferCaseEvent> events;

  TransferCaseEvent? _latestForStage(TransferCaseStatus stage) {
    for (var i = events.length - 1; i >= 0; i--) {
      if (events[i].stage == stage) return events[i];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeIdx = currentStatus.stageIndex;
    const stages = TransferCaseStatus.pipeline;

    return CockpitCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'CASE LIFECYCLE TIMELINE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: scheme.primary,
                ),
              ),
              const Spacer(),
              Text(
                '${events.length} event${events.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < stages.length; i++) ...[
            Builder(builder: (_) {
              final stage = stages[i];
              final isDone = currentStatus == TransferCaseStatus.completed ||
                  (activeIdx >= 0 && i < activeIdx);
              final isCurrent = currentStatus != TransferCaseStatus.completed &&
                  stage == currentStatus;
              final event = _latestForStage(stage);
              final dotColor = isDone
                  ? scheme.secondary
                  : isCurrent
                      ? stage.color
                      : scheme.outlineVariant;

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Column(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: isDone
                                  ? scheme.secondary
                                  : isCurrent
                                      ? stage.color.withValues(alpha: 0.2)
                                      : Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: dotColor,
                                width: isCurrent ? 2.5 : 1.5,
                              ),
                            ),
                            child: isDone
                                ? const Icon(Icons.check, size: 12, color: Colors.white)
                                : isCurrent
                                    ? Center(
                                        child: Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: stage.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      )
                                    : null,
                          ),
                          if (i < stages.length - 1)
                            Expanded(
                              child: Container(
                                width: 2,
                                margin: const EdgeInsets.symmetric(vertical: 3),
                                color: isDone
                                    ? scheme.secondary.withValues(alpha: 0.6)
                                    : scheme.outlineVariant.withValues(alpha: 0.5),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: i < stages.length - 1 ? 14 : 2,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  stage.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: (isDone || isCurrent)
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: (isDone || isCurrent)
                                        ? scheme.onSurface
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                                const Spacer(),
                                if (event != null)
                                  Text(
                                    Formatters.relativeTime(event.createdAt),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            if (event != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                '${event.actorName}${event.note.isNotEmpty ? ' · ${event.note}' : ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
