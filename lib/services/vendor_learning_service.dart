import '../models/vendor_mapping.dart';
import 'database_service.dart';

class VendorLearningService {
  static final VendorLearningService instance = VendorLearningService._init();
  VendorLearningService._init();

  /// Normalize a vendor name for matching purposes.
  /// "SWIGGY ORDER", "Swiggy", "swiggy@axisbank" all become "swiggy"
  String normalizeVendorName(String vendor) {
    String normalized = vendor.trim().toLowerCase();

    // Remove UPI suffixes: swiggy@axisbank → swiggy
    if (normalized.contains('@')) {
      normalized = normalized.split('@').first;
    }

    // Remove common suffixes
    final suffixes = [
      'order', 'orders', 'india', 'pvt', 'ltd', 'private', 'limited',
      'inc', 'llp', 'llc', 'payments', 'payment', 'pay',
    ];
    for (var suffix in suffixes) {
      normalized = normalized.replaceAll(RegExp('\\b$suffix\\b'), '');
    }

    // Remove special characters, keep only alphanumeric and spaces
    normalized = normalized.replaceAll(RegExp(r'[^a-z0-9\s]'), '');

    // Collapse whitespace and trim
    normalized = normalized.replaceAll(RegExp(r'\s+'), ' ').trim();

    return normalized;
  }

  /// Try to find a matching vendor in our learned mappings.
  /// Returns the VendorMapping if found, null otherwise.
  Future<VendorMapping?> findVendorMapping(String vendor) async {
    final normalized = normalizeVendorName(vendor);
    if (normalized.isEmpty) return null;

    // Exact match first
    final exactMatch = await DatabaseService.instance.getVendorMapping(normalized);
    if (exactMatch != null) return exactMatch;

    // Fuzzy match: check if any stored vendor contains this name or vice versa
    final allMappings = await DatabaseService.instance.getAllVendorMappings();
    for (var mapping in allMappings) {
      if (mapping.normalizedName.contains(normalized) ||
          normalized.contains(mapping.normalizedName)) {
        return mapping;
      }
    }

    return null;
  }

  /// Auto-categorize a transaction based on vendor name.
  /// Returns the category string if a mapping is found, null otherwise.
  Future<String?> autoCategorize(String? vendor) async {
    if (vendor == null || vendor.isEmpty) return null;

    final mapping = await findVendorMapping(vendor);
    if (mapping != null) {
      // Increment usage count for this vendor
      await DatabaseService.instance.incrementVendorUsage(mapping.normalizedName);
      return mapping.category;
    }

    return null;
  }

  /// Learn a new vendor → category mapping, or update an existing one.
  Future<void> learnMapping(String vendor, String category) async {
    final normalized = normalizeVendorName(vendor);
    if (normalized.isEmpty) return;

    final existing = await DatabaseService.instance.getVendorMapping(normalized);
    if (existing != null) {
      // Update existing mapping
      await DatabaseService.instance.updateVendorMapping(
        existing.copyWith(
          category: category,
          usageCount: existing.usageCount + 1,
          lastUsed: DateTime.now(),
        ),
      );
    } else {
      // Create new mapping
      await DatabaseService.instance.insertVendorMapping(
        VendorMapping(
          vendorName: _titleCase(vendor),
          normalizedName: normalized,
          category: category,
        ),
      );
    }
  }

  /// Convert a string to Title Case for display
  String _titleCase(String input) {
    if (input.isEmpty) return input;
    // Remove UPI suffix for display
    String clean = input;
    if (clean.contains('@')) {
      clean = clean.split('@').first;
    }
    return clean
        .split(RegExp(r'[\s_]+'))
        .where((w) => w.isNotEmpty)
        .map((word) =>
            word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }
}
