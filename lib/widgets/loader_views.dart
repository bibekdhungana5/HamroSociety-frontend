import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';
import '../providers/loaders.dart';
import 'common.dart';

/// Shows loading, then the error or the data.
class DataView<T> extends StatelessWidget {
  const DataView({super.key, required this.loader, required this.builder});

  final DataLoader<T> loader;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: loader,
        builder: (context, _) {
          if (loader.error != null) return ErrorView(message: loader.error!, onRetry: loader.load);
          final data = loader.data;
          if (data == null) return const Center(child: CircularProgressIndicator());
          return builder(context, data);
        },
      );
}

/// A list with loading, error, empty, pull to refresh and "load more when scrolling".
class PagedView<T> extends StatelessWidget {
  const PagedView({
    super.key,
    required this.loader,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyTitle,
    this.emptyText,
    this.header = const [],
  });

  final ListLoader<T> loader;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptyText;
  final List<Widget> header;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: loader,
        builder: (context, _) => RefreshIndicator(
          onRefresh: loader.refresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (scroll) {
              if (scroll.metrics.axis == Axis.vertical && scroll.metrics.extentAfter < 300) loader.loadMore();
              return false;
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(AppSizes.page, 8, AppSizes.page, 24),
              itemCount: header.length + loader.items.length + 1,
              itemBuilder: (context, i) {
                if (i < header.length) return header[i];
                final index = i - header.length;
                return index < loader.items.length ? itemBuilder(context, loader.items[index]) : _end();
              },
            ),
          ),
        ),
      );

  Widget _end() {
    if (loader.error != null) return ErrorView(message: loader.error!, onRetry: loader.retry);
    if (loader.loading && (loader.items.isEmpty || loader.hasMore)) {
      return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    }
    if (loader.items.isEmpty) return MessageView(icon: emptyIcon, title: emptyTitle, text: emptyText);
    if (loader.hasMore) {
      return TextButton(onPressed: loader.loadMore, child: const Text('Load more'));
    }
    return const SizedBox.shrink();
  }
}
