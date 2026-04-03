import 'package:flutter/material.dart';

import '../models/structured_response.dart';

class StructuredCard extends StatelessWidget {
  final String content;

  const StructuredCard({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final response = StructuredResponse.tryParse(content);

    if (response == null) {
      // Fallback to plain text if JSON parsing fails
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(content),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ideas section
        if (response.ideas.isNotEmpty) ...[
          _SectionHeader(icon: Icons.lightbulb_outline, title: 'Ideas'),
          ...response.ideas.map((idea) => _IdeaCard(idea: idea)),
          const SizedBox(height: 16),
        ],

        // Pros & Cons section
        if (response.prosCons.isNotEmpty) ...[
          _SectionHeader(icon: Icons.balance_outlined, title: 'Pros & Cons'),
          ...response.prosCons.map((pc) => _ProConCard(proCon: pc)),
          const SizedBox(height: 16),
        ],

        // Action Items section
        if (response.actionItems.isNotEmpty) ...[
          _SectionHeader(icon: Icons.checklist, title: 'Action Items'),
          Card(
            child: Column(
              children: response.actionItems.map((item) {
                return _ActionItemTile(item: item);
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Questions section
        if (response.questions.isNotEmpty) ...[
          _SectionHeader(icon: Icons.help_outline, title: 'Questions to Explore'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: response.questions
                    .map((q) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.arrow_right,
                                  size: 20, color: theme.colorScheme.primary),
                              const SizedBox(width: 8),
                              Expanded(child: Text(q)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  final Idea idea;

  const _IdeaCard({required this.idea});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    idea.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (idea.category != null)
                  Chip(
                    label: Text(idea.category!,
                        style: const TextStyle(fontSize: 11)),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              idea.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProConCard extends StatelessWidget {
  final ProCon proCon;

  const _ProConCard({required this.proCon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              proCon.topic,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.thumb_up_outlined,
                              size: 16, color: Colors.green.shade700),
                          const SizedBox(width: 4),
                          Text('Pros',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                  fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ...proCon.pros.map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text('+ $p',
                                style: const TextStyle(fontSize: 13)),
                          )),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.thumb_down_outlined,
                              size: 16, color: Colors.red.shade700),
                          const SizedBox(width: 4),
                          Text('Cons',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red.shade700,
                                  fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ...proCon.cons.map((c) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text('- $c',
                                style: const TextStyle(fontSize: 13)),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionItemTile extends StatefulWidget {
  final ActionItem item;

  const _ActionItemTile({required this.item});

  @override
  State<_ActionItemTile> createState() => _ActionItemTileState();
}

class _ActionItemTileState extends State<_ActionItemTile> {
  late bool _checked;

  @override
  void initState() {
    super.initState();
    _checked = widget.item.isCompleted;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priorityColor = switch (widget.item.priority) {
      'high' => Colors.red.shade700,
      'medium' => Colors.orange.shade700,
      'low' => Colors.green.shade700,
      _ => theme.colorScheme.onSurfaceVariant,
    };

    return CheckboxListTile(
      value: _checked,
      onChanged: (v) => setState(() => _checked = v ?? false),
      title: Text(
        widget.item.task,
        style: TextStyle(
          fontSize: 14,
          decoration: _checked ? TextDecoration.lineThrough : null,
          color: _checked ? theme.colorScheme.onSurfaceVariant : null,
        ),
      ),
      secondary: widget.item.priority != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: priorityColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.item.priority!.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: priorityColor,
                ),
              ),
            )
          : null,
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
    );
  }
}
