import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../data/models/channel.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final channelsAsync = ref.watch(channelsProvider);
    return Shell(
      title: 'Busca',
      subtitle: 'Pesquise canais',
      selectedRail: 0,
      body: channelsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppTheme.muted))),
        data: (channels) {
          final results = _q.isEmpty
              ? <Channel>[]
              : channels
                  .where((c) =>
                      c.name.toLowerCase().contains(_q.toLowerCase()) ||
                      c.primaryGroup.toLowerCase().contains(_q.toLowerCase()))
                  .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: SizedBox(
                  width: 420,
                  height: 42,
                  child: TextField(
                    autofocus: true,
                    style: const TextStyle(color: AppTheme.text, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'Digite o nome do canal ou categoria...',
                      prefixIcon: Icon(Icons.search, size: 20),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
              ),
              Expanded(
                child: _q.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_rounded, title: 'Digite para buscar canais')
                    : results.isEmpty
                        ? const EmptyState(icon: Icons.tv_off_rounded, title: 'Nenhum canal encontrado')
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                            itemCount: results.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              final ch = results[i];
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
                                          Text(ch.primaryGroup,
                                              style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.play_circle_fill_rounded, color: AppTheme.primary, size: 22),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}
