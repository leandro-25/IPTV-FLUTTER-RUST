import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../data/models/movie.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class SeriesScreen extends ConsumerWidget {
  const SeriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(seriesProvider);
    return Shell(
      title: 'Séries',
      subtitle: 'Catálogo',
      selectedRail: 4,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppTheme.muted))),
        data: (items) => _Grid(items: items),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  final List<Movie> items;
  const _Grid({required this.items});
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyState(icon: Icons.tv_off_rounded, title: 'Nenhuma série');
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        childAspectRatio: 0.64,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => _Card(movie: items[i]),
    );
  }
}

class _Card extends StatelessWidget {
  final Movie movie;
  const _Card({required this.movie});
  @override
  Widget build(BuildContext context) {
    return FocusCard(
      onTap: () => context.push('/movie?id=${Uri.encodeComponent(movie.id)}&title=${Uri.encodeComponent(movie.title)}'),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: AppTheme.surfaceHigh,
                child: movie.poster != null
                    ? Image.network(movie.poster!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.tv_rounded, color: AppTheme.outlineVariant, size: 40)))
                    : const Center(child: Icon(Icons.tv_rounded, color: AppTheme.outlineVariant, size: 40)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Text(movie.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500, height: 1.38)),
            ),
          ],
        ),
      ),
    );
  }
}
