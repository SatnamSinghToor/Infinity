/// Utility functions for the Eid festival storefront.

/// Format price in Indian rupees.
String eidRupees(num? amount) =>
    amount != null ? '₹${amount.toStringAsFixed(0)}' : '₹0';

// Voice listening states for Eid
enum EidVoiceState { listening, notListening }

// Calendar event types for Eid
enum EidCalendarEvent { main, apparel, sweets, gifting, decor, prayer }