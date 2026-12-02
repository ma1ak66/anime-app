import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../services/anime_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';
import '../widgets/error_view.dart';

class FavPage extends StatefulWidget {
  const FavPage({super.key});

  @override
  State<FavPage> createState() => _FavPageState();
}

class _FavPageState extends State<FavPage> {
  List<Anime> _animes = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    debugPrint('Fav: initState');
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ids = await FavouritesService.getIds();
      // ONE request: GET /anime?filter[id]=1,5,11
      final animes = await AnimeService.getByIds(ids);
      if (!mounted) return;
      setState(() {
        _animes = animes;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _remove(Anime anime) async {
    // Update the screen first, so the card disappears right away.
    setState(() => _animes.removeWhere((a) => a.id == anime.id));
    await FavouritesService.remove(anime.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      drawer: const AppDrawer(current: '/fav'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_animes.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 56, color: Colors.grey),
            SizedBox(height: 12),
            Text('No favourites yet'),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.62,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _animes.length,
      itemBuilder: (context, index) {
        final anime = _animes[index];
        return AnimeCard(
          key: ValueKey(anime.id),
          anime: anime,
          isFavourite: true,
          onToggleFavourite: () => _remove(anime),
        );
      },
    );
  }
}
