import 'package:flutter/material.dart';
import '../../core/local/drafts_database.dart';
import '../../core/state/drafts_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import '../create_listing/create_listing_page.dart';
import '../home/widgets/swap_item_image.dart';

/// Displays locally stored SQLite listing drafts with full CRUD:
/// Create, Read, Update (tap to edit), and Delete.
class SavedDraftsPage extends StatelessWidget {
  const SavedDraftsPage({super.key});

  Future<void> _openCreateOrEdit(
    BuildContext context, {
    ListingDraft? draft,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateListingPage(existingDraft: draft),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DraftsProvider provider,
    ListingDraft draft,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete draft?'),
        content: Text(
          '"${draft.title.isEmpty ? 'Untitled draft' : draft.title}" will be deleted from local storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: SwapColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && draft.id != null) {
      await provider.deleteDraft(draft.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Draft deleted')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = maybeWatch<DraftsProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: SwapColors.ink,
        elevation: 0,
        title: const Text('Saved Drafts'),
        actions: [
          IconButton(
            tooltip: 'New Draft',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _openCreateOrEdit(context),
          ),
        ],
      ),
      body: provider == null
          ? const Center(child: Text('Drafts unavailable'))
          : provider.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: SwapColors.ink),
                )
              : provider.drafts.isEmpty
                  ? _buildEmptyState(context)
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: provider.drafts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final draft = provider.drafts[index];
                        final firstPhoto = draft.photoPaths.isNotEmpty
                            ? draft.photoPaths.first
                            : '';
                        return InkWell(
                          onTap: () => _openCreateOrEdit(context, draft: draft),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SwapColors.border),
                            ),
                            child: Row(
                              children: [
                                SwapItemImage(
                                  imageUrl: firstPhoto,
                                  width: 58,
                                  height: 58,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        draft.title.isEmpty
                                            ? 'Untitled Draft'
                                            : draft.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: SwapColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        [
                                          if (draft.category.isNotEmpty)
                                            draft.category,
                                          if (draft.condition.isNotEmpty)
                                            draft.condition,
                                          if (draft.category.isEmpty &&
                                              draft.condition.isEmpty)
                                            'Tap to edit draft',
                                        ].join(' · '),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: SwapColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit Draft',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                    color: SwapColors.inkSoft,
                                  ),
                                  onPressed: () =>
                                      _openCreateOrEdit(context, draft: draft),
                                ),
                                IconButton(
                                  tooltip: 'Delete Draft',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: SwapColors.danger,
                                  ),
                                  onPressed: () =>
                                      _confirmDelete(context, provider, draft),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: SwapColors.fill,
              child: Icon(
                Icons.inventory_2_outlined,
                size: 28,
                color: SwapColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No saved drafts yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: SwapColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Save a listing draft locally in SQLite to finish and publish later.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: SwapColors.muted),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () => _openCreateOrEdit(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: SwapColors.ink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create Draft'),
            ),
          ],
        ),
      ),
    );
  }
}
