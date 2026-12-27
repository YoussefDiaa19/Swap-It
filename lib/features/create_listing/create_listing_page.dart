import 'package:flutter/material.dart';
import '../../core/local/drafts_database.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/drafts_provider.dart';
import '../../core/state/listings_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/state/settings_provider.dart';
import '../../core/theme/swap_colors.dart';
import '../../core/widgets/photo_picker_sheet.dart';
import '../home/models/swap_item.dart';
import '../profile/saved_drafts_page.dart';
import 'widgets/choice_chips_field.dart';
import 'widgets/item_specs_section.dart';
import 'widgets/photo_upload_section.dart';
import 'widgets/wishlist_priorities_section.dart';

/// "List an Item" form.
///
/// Supports:
/// - Picking real photos via Camera or Gallery ([showPhotoSourceSheet])
/// - Saving / updating local SQLite drafts ([DraftsProvider])
/// - Publishing new listings to [ListingsProvider] (and Supabase when signed in)
class CreateListingPage extends StatefulWidget {
  final ListingDraft? existingDraft;
  final SwapItem? existingItem;

  const CreateListingPage({
    super.key,
    this.existingDraft,
    this.existingItem,
  });

  @override
  State<CreateListingPage> createState() => _CreateListingPageState();
}

class _CreateListingPageState extends State<CreateListingPage> {
  static const List<String> _categories = [
    'Electronics',
    'Fashion',
    'Books',
    'Home',
    'Photography',
  ];
  static const List<String> _conditions = [
    'MINT',
    'LIKE NEW',
    'EXCELLENT',
    'GOOD',
    'FAIR',
  ];
  static const int _maxPhotos = 5;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _customBrandController;
  late final TextEditingController _customValueController;
  late final TextEditingController _customYearController;
  late final TextEditingController _featureBadgeController;
  late final List<TextEditingController> _priorityControllers;

  late List<String> _photoPaths;
  String? _category;
  String? _condition;
  String? _selectedBrand;
  String? _selectedValue;
  String? _selectedYearOrModel;
  bool _cashOffsetAllowed = true;
  bool _showSelectionErrors = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.existingDraft;
    final item = widget.existingItem;
    _titleController = TextEditingController(
      text: draft?.title ?? item?.title ?? '',
    );
    _descriptionController = TextEditingController(
      text: draft?.description ?? item?.description ?? '',
    );
    _featureBadgeController = TextEditingController(
      text: item?.featureBadge ?? '',
    );
    _customBrandController = TextEditingController();
    _customValueController = TextEditingController();
    _customYearController = TextEditingController();
    final initialPriorities = draft?.priorities ??
        item?.priorities.map((p) => p.title).toList() ??
        const <String>[];
    _priorityControllers = List.generate(
      3,
      (i) => TextEditingController(
        text: i < initialPriorities.length ? initialPriorities[i] : '',
      ),
    );
    final itemPhotos = item == null
        ? const <String>[]
        : (item.additionalImages.isNotEmpty
            ? item.additionalImages
            : (item.imageUrl.isNotEmpty ? [item.imageUrl] : const <String>[]));
    _photoPaths = List<String>.from(draft?.photoPaths ?? itemPhotos);
    final initialCat = draft?.category ?? item?.category;
    final initialCond = draft?.condition ?? item?.condition;
    _category = (initialCat != null && _categories.contains(initialCat))
        ? initialCat
        : null;
    _condition = (initialCond != null && _conditions.contains(initialCond))
        ? initialCond
        : null;

    if (item != null) {
      final brands = ItemSpecsSection.brandsFor(_category);
      if (item.brand.isNotEmpty && item.brand != '-') {
        if (brands.contains(item.brand)) {
          _selectedBrand = item.brand;
        } else {
          _selectedBrand = 'Other';
          _customBrandController.text = item.brand;
        }
      }
      if (item.estimatedValue.isNotEmpty && item.estimatedValue != '-') {
        if (ItemSpecsSection.valueRanges.contains(item.estimatedValue)) {
          _selectedValue = item.estimatedValue;
        } else {
          _selectedValue = 'Custom';
          _customValueController.text = item.estimatedValue;
        }
      }
      final years = ItemSpecsSection.yearOptionsFor(_category);
      if (item.yearOrModel.isNotEmpty && item.yearOrModel != '-') {
        if (years.contains(item.yearOrModel)) {
          _selectedYearOrModel = item.yearOrModel;
        } else {
          _selectedYearOrModel = 'Custom';
          _customYearController.text = item.yearOrModel;
        }
      }
    }

    final defaultCash =
        maybeRead<SettingsProvider>(context)?.acceptCashOffset ?? true;
    _cashOffsetAllowed =
        draft?.cashOffsetAllowed ?? item?.cashOffsetAllowed ?? defaultCash;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _customBrandController.dispose();
    _customValueController.dispose();
    _customYearController.dispose();
    _featureBadgeController.dispose();
    for (final c in _priorityControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhoto() async {
    if (_photoPaths.length >= _maxPhotos) return;
    final path = await showPhotoSourceSheet(context);
    if (path != null && mounted) {
      setState(() => _photoPaths.add(path));
    }
  }

  void _removePhoto(int index) {
    setState(() => _photoPaths.removeAt(index));
  }

  Future<void> _saveDraft() async {
    final draftsProvider = maybeRead<DraftsProvider>(context);
    if (draftsProvider == null) return;

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final priorities = _priorityControllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (title.isEmpty && description.isEmpty && _photoPaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a title, description, or photo before saving.'),
        ),
      );
      return;
    }

    final draft = ListingDraft(
      id: widget.existingDraft?.id,
      title: title,
      category: _category ?? '',
      condition: _condition ?? '',
      description: description,
      photoPaths: _photoPaths,
      priorities: priorities,
      cashOffsetAllowed: _cashOffsetAllowed,
      updatedAt: DateTime.now(),
    );

    if (widget.existingDraft?.id != null) {
      await draftsProvider.updateDraft(draft);
    } else {
      await draftsProvider.createDraft(draft);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.existingDraft?.id != null
              ? 'Draft updated in local SQLite storage'
              : 'Saved to SQLite drafts',
        ),
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final selectionsValid = _category != null && _condition != null;
    setState(() => _showSelectionErrors = true);
    if (!formValid || !selectionsValid) return;

    setState(() => _isSubmitting = true);

    final priorities = <SwapPriority>[];
    for (int i = 0; i < _priorityControllers.length; i++) {
      final text = _priorityControllers[i].text.trim();
      if (text.isNotEmpty) {
        priorities.add(
          SwapPriority(rank: priorities.length + 1, title: text, subtitle: ''),
        );
      }
    }

    final auth = maybeRead<AuthProvider>(context);
    final user = auth?.currentUser;
    final handle = user != null ? '@${user.username}' : '@alex_trades';

    final resolvedBrand = _selectedBrand == 'Other'
        ? _customBrandController.text.trim()
        : (_selectedBrand ?? '');
    final resolvedValue = _selectedValue == 'Custom'
        ? _customValueController.text.trim()
        : (_selectedValue ?? '');
    final resolvedYear = _selectedYearOrModel == 'Custom'
        ? _customYearController.text.trim()
        : (_selectedYearOrModel ?? '');
    final featureBadgeText = _featureBadgeController.text.trim();

    final title = _titleController.text.trim();
    final existing = widget.existingItem;
    final item = existing != null
        ? existing.copyWith(
            title: title,
            shortTitle:
                title.length > 15 ? '${title.substring(0, 15)}...' : title,
            condition: _condition!,
            conditionDetail: '${_condition!} CONDITION',
            imageUrl: _photoPaths.isNotEmpty ? _photoPaths.first : '',
            additionalImages: List<String>.from(_photoPaths),
            category: _category!,
            brand: resolvedBrand.isNotEmpty ? resolvedBrand : '-',
            estimatedValue: resolvedValue.isNotEmpty ? resolvedValue : '-',
            yearOrModel: resolvedYear.isNotEmpty ? resolvedYear : '-',
            featureBadge: featureBadgeText.isNotEmpty ? featureBadgeText : null,
            description: _descriptionController.text.trim(),
            wishlistSummary: priorities.isEmpty
                ? 'Open to swap offers'
                : priorities.map((p) => p.title).join(' or '),
            priorities: priorities,
            cashOffsetAllowed: _cashOffsetAllowed,
          )
        : SwapItem(
            id: 'item_${DateTime.now().millisecondsSinceEpoch}',
            ownerId: auth?.currentUserId,
            title: title,
            shortTitle:
                title.length > 15 ? '${title.substring(0, 15)}...' : title,
            condition: _condition!,
            conditionDetail: '${_condition!} CONDITION',
            location:
                user?.location.isNotEmpty == true ? user!.location : 'Cairo, EG',
            timeAgo: 'Just now',
            imageUrl: _photoPaths.isNotEmpty ? _photoPaths.first : '',
            additionalImages: List<String>.from(_photoPaths),
            category: _category!,
            brand: resolvedBrand.isNotEmpty ? resolvedBrand : '-',
            estimatedValue: resolvedValue.isNotEmpty ? resolvedValue : '-',
            yearOrModel: resolvedYear.isNotEmpty ? resolvedYear : '-',
            featureBadge: featureBadgeText.isNotEmpty ? featureBadgeText : null,
            description: _descriptionController.text.trim(),
            ownerUsername: handle,
            ownerName: user?.fullName ?? 'Alex Morgan',
            ownerAvatarUrl: user?.avatarUrl,
            memberSince: user?.memberSince ?? 'Member 2026',
            wishlistSummary: priorities.isEmpty
                ? 'Open to swap offers'
                : priorities.map((p) => p.title).join(' or '),
            priorities: priorities,
            cashOffsetAllowed: _cashOffsetAllowed,
          );

    final listingsProvider = maybeRead<ListingsProvider>(context);
    final draftsProvider = maybeRead<DraftsProvider>(context);
    bool success = true;
    if (listingsProvider != null) {
      success = existing != null
          ? await listingsProvider.updateListingDetails(item)
          : await listingsProvider.publishListing(item);
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(
            listingsProvider?.errorMessage ??
                'Could not save listing to database. Please try again.',
          ),
        ),
      );
      return;
    }

    if (widget.existingDraft?.id != null) {
      await draftsProvider?.deleteDraft(widget.existingDraft!.id!);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing != null
              ? '"$title" updated successfully!'
              : '"$title" submitted for admin approval!',
        ),
      ),
    );
    Navigator.pop(context, item);
  }

  Widget _label(SwapPalette c, String text, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                hint,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: c.subtle),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _selectionError(SwapPalette c, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        message,
        style: TextStyle(fontSize: 12, color: c.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final draftsCount = maybeWatch<DraftsProvider>(context)?.count ?? 0;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          widget.existingItem != null
              ? 'Edit Listing'
              : (widget.existingDraft != null ? 'Edit Draft' : 'List an Item'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (widget.existingDraft == null && widget.existingItem == null)
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SavedDraftsPage()),
              ),
              style: TextButton.styleFrom(foregroundColor: c.ink),
              icon: const Icon(Icons.folder_outlined, size: 18),
              label: Text('Drafts ($draftsCount)'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            _label(c, 'Photos', hint: 'Camera or Gallery · up to $_maxPhotos'),
            PhotoUploadSection(
              photoPaths: _photoPaths,
              maxPhotos: _maxPhotos,
              onAdd: _addPhoto,
              onRemove: _removePhoto,
            ),
            const SizedBox(height: 22),
            _label(c, 'Title'),
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'e.g. Leica M6 Black Chrome',
              ),
              validator: (value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Please enter a title'
                      : null,
            ),
            const SizedBox(height: 22),
            _label(c, 'Category'),
            ChoiceChipsField(
              options: _categories,
              selected: _category,
              onSelected: (v) => setState(() {
                if (_category != v) {
                  _category = v;
                  _selectedBrand = null;
                  _selectedYearOrModel = null;
                }
              }),
            ),
            if (_showSelectionErrors && _category == null)
              _selectionError(c, 'Please choose a category'),
            const SizedBox(height: 22),
            _label(c, 'Condition'),
            ChoiceChipsField(
              options: _conditions,
              selected: _condition,
              onSelected: (v) => setState(() => _condition = v),
            ),
            if (_showSelectionErrors && _condition == null)
              _selectionError(c, 'Please choose a condition'),
            const SizedBox(height: 22),
            _label(c, 'Item Specifications', hint: 'Brand, value & edition'),
            ItemSpecsSection(
              category: _category,
              selectedBrand: _selectedBrand,
              selectedValue: _selectedValue,
              selectedYearOrModel: _selectedYearOrModel,
              customBrandController: _customBrandController,
              customValueController: _customValueController,
              customYearController: _customYearController,
              featureBadgeController: _featureBadgeController,
              onBrandChanged: (v) => setState(() => _selectedBrand = v),
              onValueChanged: (v) => setState(() => _selectedValue = v),
              onYearChanged: (v) => setState(() => _selectedYearOrModel = v),
            ),
            const SizedBox(height: 22),
            _label(c, 'Description'),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Describe the item, any flaws, what is included...',
              ),
            ),
            const SizedBox(height: 10),
            _label(c, 'Wishlist priorities', hint: 'What would you swap for?'),
            WishlistPrioritiesSection(controllers: _priorityControllers),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _cashOffsetAllowed,
              onChanged: (v) => setState(() => _cashOffsetAllowed = v),
              title: Text(
                'Allow cash offset',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              subtitle: Text(
                'Accept a small cash top-up to balance the trade value.',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _isSubmitting ? null : _saveDraft,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.ink,
                      side: BorderSide(color: c.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      widget.existingDraft != null
                          ? 'Update Draft'
                          : 'Save Draft',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.ink,
                      foregroundColor: c.onInk,
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: c.onInk,
                            ),
                          )
                        : Text(
                            widget.existingItem != null
                                ? 'Save Changes'
                                : 'Publish Listing',
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
