import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/craft_route.dart';
import '../core/utils/formatters.dart';
import '../models/craft_project.dart';
import '../providers/craft_provider.dart';
import '../widgets/cockpit_card.dart';
import '../widgets/condition_badge.dart';
import '../widgets/empty_state.dart';
import 'add_edit_project_screen.dart';
import 'project_detail_screen.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final projects = provider.filteredProjects;

    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 78),
        child: FloatingActionButton.extended(
          onPressed: () => CraftRoute.push<void>(context, const AddEditProjectScreen()),
          icon: const Icon(Icons.add),
          label: const Text('New project'),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('All (${provider.projects.length})'),
                    selected: provider.selectedProjectStatus == null,
                    onSelected: (_) => provider.setProjectStatusFilter(null),
                  ),
                ),
                ...ProjectStatus.values.map((status) {
                  final count = provider.projects
                      .where((p) => p.status == status)
                      .length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${status.label} ($count)'),
                      selected: provider.selectedProjectStatus == status,
                      onSelected: (selected) {
                        provider.setProjectStatusFilter(selected ? status : null);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: projects.isEmpty
                ? EmptyState(
                    icon: Icons.construction_outlined,
                    title: 'No projects yet',
                    message:
                        'Plan upcycling and craft projects, then link supplies to automatically track stock usage.',
                    actionLabel: 'Create project',
                    onAction: () =>
                        CraftRoute.push<void>(context, const AddEditProjectScreen()),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 170),
                    itemCount: projects.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) =>
                        _ProjectCard(project: projects[idx]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final CraftProject project;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final links = provider.materialsForProject(project.id!);
    final estCost = provider.estimatedCostForProject(project.id!);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return CockpitCard(
      padding: const EdgeInsets.all(16),
      onTap: () => CraftRoute.push<void>(
        context,
        ProjectDetailScreen(projectId: project.id!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: switch (project.status) {
                ProjectStatus.planned => 0.15,
                ProjectStatus.inProgress => 0.55,
                ProjectStatus.completed => 1.0,
              },
              minHeight: 3.5,
              backgroundColor: scheme.outlineVariant.withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(project.status.color),
            ),
          ),
          const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      project.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ProjectStatusBadge(status: project.status),
                ],
              ),
              if (project.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  project.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.inventory_2_outlined,
                      size: 16, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 5),
                  Text(
                    '${links.length} material${links.length == 1 ? '' : 's'}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (estCost > 0) ...[
                    Text(
                      '  ·  ${Formatters.currency(estCost)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (project.dueDate != null) ...[
                    Icon(Icons.event_outlined,
                        size: 15, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      Formatters.shortDate(project.dueDate!),
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
        ],
      ),
    );
  }
}
