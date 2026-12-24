import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channelsAsync = ref.watch(channelsProvider);
    final dl = ref.watch(downloadsProvider);
    return Shell(
      title: 'Downloads',
      subtitle: 'Conteúdo salvo para assistir offline',
      selectedRail: 6,
      body: channelsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppTheme.muted))),
        data: (channels) {
          final dlChannels = channels.where((c) => dl.contains(c.id)).toList();
          if (dlChannels.isEmpty) {
            return const EmptyState(
              icon: Icons.download_done_rounded,
              title: 'Nenhum download ainda',
              subtitle: 'Marque canais com ↓ para salvar aqui',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            itemCount: dlChannels.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final ch = dlChannels[i];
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
                      icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.muted),
                      onPressed: () => ref.read(downloadsProvider.notifier).toggle(ch.id),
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
