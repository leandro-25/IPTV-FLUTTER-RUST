import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channelsAsync = ref.watch(channelsProvider);
    final favs = ref.watch(favoritesProvider);
    return Shell(
      title: 'Minha lista',
      subtitle: 'Seus canais salvos',
      selectedRail: 5,
      body: channelsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppTheme.muted))),
        data: (channels) {
          final favChannels = channels.where((c) => favs.contains(c.id)).toList();
          if (favChannels.isEmpty) {
            return const EmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'Nenhum favorito ainda',
              subtitle: 'Marque canais com ❤ para aparecerem aqui',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            itemCount: favChannels.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final ch = favChannels[i];
              return FocusCard(
                onTap: () => context.push('/player', extra: ch),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      height: 32,
                      child: LogoImage(
                        url: ch.logo,
                        fit: BoxFit.contain,
                        fallback: const Icon(Icons.tv_rounded, color: AppTheme.outlineVariant, size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ch.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppTheme.text, fontSize: 14, fontWeight: FontWeight.w500)),
                          Text(ch.primaryGroup, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.play_circle_fill_rounded, color: AppTheme.primary),
                      onPressed: () => context.push('/player', extra: ch),
                    ),
                    IconButton(
                      icon: const Icon(Icons.favorite_rounded, color: AppTheme.live),
                      onPressed: () => ref.read(favoritesProvider.notifier).toggle(ch.id),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
