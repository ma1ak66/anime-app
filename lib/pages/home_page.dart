import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../services/anime_service.dart';
import '../services/auth_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';
import '../widgets/error_view.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Anime> _animes = [];
  Set<String> _favIds = {}; // Home keeps its OWN copy (see Part C)
  String _query = '';
  int _offset = 0;
  int _requestId = 0; // lets us ignore answers of old requests
  bool _hasNext = true;
  bool _isFetching = false; // true while ANY page request is running
  bool _isLoadingMore = false; // true only for page 2, 3, ...
  String? _error; // error of the first page

  @override
  void initState() {
    super.initState();
    debugPrint('Home: initState');
    _scrollController.addListener(_onScroll);
    _loadFavourites();
    _loadFirstPage();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ---------- data ----------

  Future<void> _loadFavourites() async {
    final ids = await FavouritesService.getIds();
    if (!mounted) return;
    setState(() => _favIds = ids.toSet());
  }

  /// First page: used at start, for a new search, Retry and pull to refresh.
  /// [clear] false (pull to refresh) keeps the old list until new data comes.
  Future<void> _loadFirstPage({bool clear = true}) async {
    final id = ++_requestId;
    setState(() {
      _isFetching = true;
      _isLoadingMore = false;
      _error = null;
      if (clear) {
        _animes = [];
        _hasNext = true;
      }
    });
    try {
      final page = await AnimeService.getPage(offset: 0, search: _query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _animes = page.items;
        _offset = AnimeService.pageSize;
        _hasNext = page.hasNext;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      if (_animes.isEmpty) {
        setState(() => _error = e.message);
      } else {
        _showSnack(e.message); // refresh failed, keep the old list
      }
    } finally {
      if (mounted && id == _requestId) setState(() => _isFetching = false);
    }
  }

  /// Page 2, 3, ... Guards: no double requests, stop at the end.
  Future<void> _loadMore() async {
    if (_isFetching || !_hasNext || _animes.isEmpty) return;
    final id = _requestId;
    setState(() {
      _isFetching = true;
      _isLoadingMore = true;
    });
    try {
      final page = await AnimeService.getPage(offset: _offset, search: _query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _animes = [..._animes, ...page.items];
        _offset += AnimeService.pageSize;
        _hasNext = page.hasNext;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      _showSnack(e.message); // scrolling again retries (offset did not move)
    } finally {
      if (mounted && id == _requestId) {
        setState(() {
          _isFetching = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) _loadMore();
  }

  // ---------- search ----------

  void _onSearchChanged(String text) {
    setState(() {}); // shows or hides the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _applySearch(text));
  }

  void _applySearch(String text) {
    final query = text.trim();
    if (query == _query) return;
    _query = query;
    _loadFirstPage();
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    _applySearch('');
  }

  // ---------- favourites ----------

  Future<void> _toggleFavourite(String id) async {
    final nowFavourite = await FavouritesService.toggle(id);
    if (!mounted) return;
    setState(() {
      if (nowFavourite) {
        _favIds.add(id);
      } else {
        _favIds.remove(id);
      }
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Anime'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService.instance.logout(),
          ),
        ],
      ),
      drawer: const AppDrawer(current: '/home'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (text) {
                _debounce?.cancel();
                _applySearch(text);
              },
              decoration: InputDecoration(
                hintText: 'Search anime',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_animes.isEmpty) {
      if (_error != null) {
        return ErrorView(message: _error!, onRetry: _loadFirstPage);
      }
      if (_isFetching) {
        return const Center(child: CircularProgressIndicator());
      }
      return RefreshIndicator(
        onRefresh: () => _loadFirstPage(clear: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 160),
            Center(
              child: Text(
                _query.isEmpty ? 'No anime found.' : 'No results for "$_query"',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadFirstPage(clear: false),
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(8),
            sliver: SliverGrid.builder(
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
                  isFavourite: _favIds.contains(anime.id),
                  onToggleFavourite: () => _toggleFavourite(anime.id),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: _isLoadingMore
                  ? const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const SizedBox(height: 24),
            ),
          ),
        ],
      ),
    );
  }
}
