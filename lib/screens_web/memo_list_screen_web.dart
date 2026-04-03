import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../providers_web/memo_provider_web.dart';
import '../features/memo/models/memo_model.dart';

class MemoListScreenWeb extends ConsumerStatefulWidget {
  const MemoListScreenWeb({super.key});

  @override
  ConsumerState<MemoListScreenWeb> createState() => _MemoListScreenWebState();
}

class _MemoListScreenWebState extends ConsumerState<MemoListScreenWeb> {
  bool _isSearching = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memosAsync = ref.watch(memosWebProvider);
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search memos...',
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  ref.read(memoSearchQueryWebProvider.notifier).state = value;
                },
              )
            : const Text('MemoMind'),
        leading: _isSearching
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() => _isSearching = false);
                  _searchController.clear();
                  ref.read(memoSearchQueryWebProvider.notifier).state = '';
                },
              )
            : null,
        actions: [
          if (!_isSearching)
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _isSearching = true),
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go('/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      body: memosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (memos) {
          final query = ref.watch(memoSearchQueryWebProvider).toLowerCase();
          final filtered = query.isEmpty
              ? memos
              : memos.where((m) =>
                  m.title.toLowerCase().contains(query) ||
                  m.body.toLowerCase().contains(query) ||
                  m.tags.any((t) => t.toLowerCase().contains(query))).toList();

          if (filtered.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.note_add_outlined,
                    size: 80,
                    color:
                        theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    query.isEmpty ? 'No memos yet' : 'No results',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    query.isEmpty
                        ? 'Tap + to capture your first idea'
                        : 'Try a different search',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant
                          .withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            );
          }

          return Center(
            child: Container(
              constraints: BoxConstraints(
                  maxWidth: screenWidth > 800 ? 700 : double.infinity),
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  return _MemoCardWeb(
                    memo: filtered[index],
                    onTap: () => context.go('/memo/${filtered[index].id}'),
                    onBrainstorm: () =>
                        context.go('/brainstorm/${filtered[index].id}'),
                    onDelete: () async {
                      final service = ref.read(mockMemoServiceProvider);
                      await service.deleteMemo(filtered[index].id);
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.large(
        onPressed: () => context.go('/memo/new'),
        tooltip: 'New Memo',
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }
}

class _MemoCardWeb extends StatelessWidget {
  final MemoData memo;
  final VoidCallback onTap;
  final VoidCallback onBrainstorm;
  final VoidCallback onDelete;

  const _MemoCardWeb({
    required this.memo,
    required this.onTap,
    required this.onBrainstorm,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat.yMMMd().add_jm();

    final (syncIcon, syncColor) = switch (memo.syncStatus) {
      SyncStatusEnum.synced => (Icons.cloud_done_outlined, theme.colorScheme.primary),
      SyncStatusEnum.pending =>
        (Icons.cloud_upload_outlined, theme.colorScheme.tertiary),
      SyncStatusEnum.conflict => (Icons.warning_amber, theme.colorScheme.error),
    };

    return Dismissible(
      key: ValueKey(memo.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete, color: theme.colorScheme.onError),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        memo.title.isEmpty ? 'Untitled' : memo.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(syncIcon, size: 18, color: syncColor),
                  ],
                ),
                if (memo.body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    memo.body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (memo.tags.isNotEmpty)
                      ...memo.tags.take(3).map((tag) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Chip(
                              label:
                                  Text(tag, style: const TextStyle(fontSize: 11)),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                            ),
                          )),
                    const Spacer(),
                    Text(
                      dateFormat.format(memo.updatedAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant
                            .withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      height: 36,
                      child: OutlinedButton.icon(
                        onPressed: onBrainstorm,
                        icon: const Icon(Icons.psychology, size: 18),
                        label: const Text('Brainstorm'),
                        style: OutlinedButton.styleFrom(
                          textStyle: const TextStyle(fontSize: 12),
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        memo.mode == MemoMode.freeform
                            ? 'Freeform'
                            : 'Structured',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
