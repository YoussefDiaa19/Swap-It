import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Category-aware specification inputs (Brand, Estimated Value,
/// Year / Size / Edition, and optional Highlight Tag) for [CreateListingPage].
class ItemSpecsSection extends StatelessWidget {
  final String? category;
  final String? selectedBrand;
  final String? selectedValue;
  final String? selectedYearOrModel;
  final TextEditingController customBrandController;
  final TextEditingController customValueController;
  final TextEditingController customYearController;
  final TextEditingController featureBadgeController;
  final ValueChanged<String?> onBrandChanged;
  final ValueChanged<String?> onValueChanged;
  final ValueChanged<String?> onYearChanged;

  const ItemSpecsSection({
    super.key,
    required this.category,
    required this.selectedBrand,
    required this.selectedValue,
    required this.selectedYearOrModel,
    required this.customBrandController,
    required this.customValueController,
    required this.customYearController,
    required this.featureBadgeController,
    required this.onBrandChanged,
    required this.onValueChanged,
    required this.onYearChanged,
  });

  static List<String> brandsFor(String? category) => switch (category) {
        'Photography' => const [
            'Leica',
            'Sony',
            'Fujifilm',
            'Canon',
            'Nikon',
            'Hasselblad',
            'Ricoh',
            'Other',
          ],
        'Electronics' => const [
            'Apple',
            'Sony',
            'Nintendo',
            'Teenage Engineering',
            'Samsung',
            'Bose',
            'Valve',
            'Other',
          ],
        'Fashion' => const [
            'Maison Margiela',
            'Rick Owens',
            'Nike',
            "Arc'teryx",
            'Adidas',
            'Supreme',
            'Vintage',
            'Other',
          ],
        'Home' => const [
            'Herman Miller',
            'Braun',
            'Dyson',
            'IKEA',
            'Vitra',
            'Muji',
            'Other',
          ],
        'Books' => const [
            'Taschen',
            'Phaidon',
            'Penguin',
            'Faber & Faber',
            'Vintage First Ed.',
            'Other',
          ],
        _ => const ['Sony', 'Apple', 'Leica', 'Nike', 'Herman Miller', 'Other'],
      };

  static const List<String> valueRanges = [
    r'Under $50',
    r'~$100',
    r'~$250',
    r'~$500',
    r'~$1,000',
    r'~$2,000',
    r'~$3,500+',
    'Custom',
  ];

  static String yearLabelFor(String? category) => switch (category) {
        'Fashion' => 'Size / Fit',
        'Books' => 'Edition / Print',
        'Home' => 'Era / Style',
        'Photography' => 'Model Year',
        _ => 'Year / Model',
      };

  static List<String> yearOptionsFor(String? category) => switch (category) {
        'Photography' => const [
            '2025',
            '2024',
            '2023',
            '2020-2022',
            '2010s',
            '1990s Classic',
            'Vintage Classic',
            'Custom',
          ],
        'Fashion' => const [
            'XS',
            'S',
            'M',
            'L',
            'XL',
            'EU 39',
            'EU 40',
            'EU 41',
            'EU 42',
            'EU 43',
            'EU 44',
            'One Size',
            'Custom',
          ],
        'Books' => const [
            'First Edition',
            'Hardcover',
            'Paperback',
            "Collector's Set",
            'Custom',
          ],
        'Home' => const [
            '2020s Modern',
            'Mid-Century',
            'Vintage',
            'Compact',
            'Custom',
          ],
        _ => const [
            '2025',
            '2024',
            '2023',
            '2022',
            '2020-2021',
            'Retro / Classic',
            'Custom',
          ],
      };

  static String badgeHintFor(String? category) => switch (category) {
        'Photography' => 'e.g. 0.72x Magnification, Low Shutter Count',
        'Fashion' => 'e.g. Deadstock, Italian Leather',
        'Books' => 'e.g. Signed Copy, Dust Jacket',
        'Home' => 'e.g. Solid Walnut, Like New Mesh',
        _ => 'e.g. 256GB, Box Included',
      };

  InputDecoration _dropdownDecoration(SwapPalette c, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13.5, color: c.subtle),
      filled: true,
      fillColor: c.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final brands = brandsFor(category);
    final safeBrand = brands.contains(selectedBrand) ? selectedBrand : null;
    final safeValue =
        valueRanges.contains(selectedValue) ? selectedValue : null;
    final years = yearOptionsFor(category);
    final safeYear = years.contains(selectedYearOrModel)
        ? selectedYearOrModel
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('brand_$category'),
          initialValue: safeBrand,
          dropdownColor: c.surface,
          decoration: _dropdownDecoration(c, 'Select brand'),
          items: brands
              .map((b) => DropdownMenuItem(value: b, child: Text(b)))
              .toList(),
          onChanged: onBrandChanged,
        ),
        if (selectedBrand == 'Other') ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: customBrandController,
            decoration: const InputDecoration(
              hintText: 'Enter custom brand name...',
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estimated Value',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: safeValue,
                    isExpanded: true,
                    dropdownColor: c.surface,
                    decoration: _dropdownDecoration(c, 'Value est.'),
                    items: valueRanges
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text(v, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: onValueChanged,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    yearLabelFor(category),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: ValueKey('year_$category'),
                    initialValue: safeYear,
                    isExpanded: true,
                    dropdownColor: c.surface,
                    decoration: _dropdownDecoration(c, yearLabelFor(category)),
                    items: years
                        .map(
                          (y) => DropdownMenuItem(
                            value: y,
                            child: Text(y, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: onYearChanged,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (selectedValue == 'Custom') ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: customValueController,
            decoration: const InputDecoration(
              hintText: r'Enter custom value (e.g. ~$1,450)',
            ),
          ),
        ],
        if (selectedYearOrModel == 'Custom') ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: customYearController,
            decoration: InputDecoration(
              hintText: 'Enter ${yearLabelFor(category).toLowerCase()}...',
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'Highlight Spec Tag (optional)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: c.inkSoft,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: featureBadgeController,
          decoration: InputDecoration(
            hintText: badgeHintFor(category),
          ),
        ),
      ],
    );
  }
}
