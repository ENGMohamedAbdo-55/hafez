/// Potential future premium capabilities kept decoupled from core logic.
enum PremiumFeature {
  advancedPdfReports,
  advancedAnalytics,
  qrExport,
  extendedCustomization,
}

enum EntitlementTier { free, pro }

/// Decoupled entitlement contract so future IAP/monetization can be wired
/// without modifying domain entities, repositories, or core business logic.
abstract class EntitlementService {
  EntitlementTier get currentTier;
  bool isFeatureEnabled(PremiumFeature feature);
}

/// Default offline entitlement implementation keeping all core and enhanced
/// workflows fully functional in the free release.
class LocalEntitlementService implements EntitlementService {
  const LocalEntitlementService({this.tier = EntitlementTier.free});

  final EntitlementTier tier;

  @override
  EntitlementTier get currentTier => tier;

  @override
  bool isFeatureEnabled(PremiumFeature feature) {
    // All current features remain accessible offline without fake paywalls.
    return true;
  }
}
