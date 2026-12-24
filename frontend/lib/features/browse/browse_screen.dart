import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../data/models/channel.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});
  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen> {
  String _category = 'Todos';

  @override
  Widget build(BuildContext context) {
    final channelsAsync = ref.watch(channelsProvider);
    return Shell(
      title: 'Categorias',
      subtitle: 'Navegue por categoria',
      selectedRail: 7,
      body: channelsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppTheme.muted))),
        data: (channels) {
          final categories = <String>{'Todos'};
          for (final c in channels) {
            categories.add(c.primaryGroup);
          }
          final catList = categories.toList()..sort();
          final filtered = _category == 'Todos'
              ? channels
              : channels.where((c) => c.primaryGroup == _category).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 52,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  itemCount: catList.length,
                  itemBuilder: (context, i) {
                    final cat = catList[i];
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: SinalChip(
                        label: cat,
                        selected: cat == _category,
                        onTap: () => setState(() => _category = cat),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: FocusTraversalGroup(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      childAspectRatio: 1.05,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) => _Tile(channel: filtered[i]),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final Channel channel;
  const _Tile({required this.channel});

  @override
  Widget build(BuildContext context) {
    return FocusCard(
      onTap: () => context.push('/player', extra: channel),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: LogoImage(
              url: channel.logo,
              fit: BoxFit.contain,
              fallback: const Icon(Icons.tv_rounded, color: AppTheme.outlineVariant, size: 28),
            ),
          ),
          const SizedBox(height: 6),
          Text(channel.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.text, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
