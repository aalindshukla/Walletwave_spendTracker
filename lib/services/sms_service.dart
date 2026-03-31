import 'package:telephony/telephony.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

class SmsParseResult {
  final String message;
  final double amount;
  final String? vendor;

  SmsParseResult({
    required this.message,
    required this.amount,
    this.vendor,
  });
}

class SmsService {
  static final SmsService instance = SmsService._init();
  SmsService._init();

  final Telephony telephony = Telephony.instance;
  StreamSubscription<SmsMessage>? _subscription;
  Function(SmsParseResult)? onDebitDetected;

  // Track processed message hashes to avoid duplicates
  final Set<int> _processedMessages = {};

  Future<bool> checkPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  void startListening(Function(SmsParseResult result) onDebit) {
    onDebitDetected = onDebit;

    telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) {
        final body = message.body ?? '';
        final hash = body.hashCode;
        if (!_processedMessages.contains(hash)) {
          _processedMessages.add(hash);
          _processMessage(body);
        }
      },
      onBackgroundMessage: backgroundMessageHandler,
    );
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _processMessage(String message) {
    // Step 1: Extract amount using debit patterns
    double? amount;
    final debitPatterns = [
      RegExp(r'debited.*?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
      RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*).*?debited', caseSensitive: false),
      RegExp(r'withdrawn.*?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
      RegExp(r'paid.*?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
      RegExp(r'spent.*?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
      RegExp(r'sent.*?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
      RegExp(r'transferred.*?(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*)', caseSensitive: false),
      RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+\.?\d*).*?(?:debit|withdraw|paid|spent|sent|transfer)', caseSensitive: false),
    ];

    for (var pattern in debitPatterns) {
      final match = pattern.firstMatch(message);
      if (match != null) {
        try {
          String amountStr = match.group(1)!.replaceAll(',', '');
          amount = double.parse(amountStr);
          if (amount > 0) break;
        } catch (_) {}
      }
    }

    if (amount == null || amount <= 0) return;

    // Step 2: Extract vendor name
    String? vendor = _extractVendor(message);

    // Step 3: Notify callback
    if (onDebitDetected != null) {
      onDebitDetected!(SmsParseResult(
        message: message,
        amount: amount,
        vendor: vendor,
      ));
    }
  }

  /// Extract vendor/merchant name from SMS body
  String? _extractVendor(String message) {
    // Pattern priority order — most specific first

    // 1. "at <VENDOR>" pattern (most common)
    final atPattern = RegExp(
      r"\bat\s+([A-Za-z][A-Za-z0-9\s&.\-']+?)(?:\s+on\b|\s+ref\b|\s*\.|\s*$|\s+via\b|\s+using\b|\s+from\b)",
      caseSensitive: false,
    );
    var match = atPattern.firstMatch(message);
    if (match != null) {
      final vendor = match.group(1)?.trim();
      if (vendor != null && vendor.length > 1 && !_isGenericWord(vendor)) {
        return vendor;
      }
    }

    // 2. "to <VENDOR>" pattern
    final toPattern = RegExp(
      r"\bto\s+([A-Za-z][A-Za-z0-9\s&.\-']+?)(?:\s+on\b|\s+ref\b|\s*\.|\s*$|\s+via\b|\s+from\b|\s+for\b)",
      caseSensitive: false,
    );
    match = toPattern.firstMatch(message);
    if (match != null) {
      final vendor = match.group(1)?.trim();
      if (vendor != null && vendor.length > 1 && !_isGenericWord(vendor)) {
        return vendor;
      }
    }

    // 3. "towards <VENDOR>" pattern
    final towardsPattern = RegExp(
      r"\btowards\s+([A-Za-z][A-Za-z0-9\s&.\-']+?)(?:\s+on\b|\s+ref\b|\s*\.|\s*$)",
      caseSensitive: false,
    );
    match = towardsPattern.firstMatch(message);
    if (match != null) {
      final vendor = match.group(1)?.trim();
      if (vendor != null && vendor.length > 1 && !_isGenericWord(vendor)) {
        return vendor;
      }
    }

    // 4. UPI VPA pattern: "VPA <merchant>@<bank>"
    final vpaPattern = RegExp(
      r'VPA\s+([a-zA-Z0-9._]+)@',
      caseSensitive: false,
    );
    match = vpaPattern.firstMatch(message);
    if (match != null) {
      final upiId = match.group(1)?.trim();
      if (upiId != null && upiId.length > 1) {
        // Clean up UPI ID: remove numbers-only parts, capitalize
        final cleaned = upiId.replaceAll(RegExp(r'[._]'), ' ').trim();
        if (!RegExp(r'^\d+$').hasMatch(cleaned)) {
          return cleaned;
        }
      }
    }

    // 5. "Info: <VENDOR>" pattern (some banks)
    final infoPattern = RegExp(
      r'Info:\s*([A-Za-z][A-Za-z0-9\s&.\-]+?)(?:\s*$|\s*\.)',
      caseSensitive: false,
    );
    match = infoPattern.firstMatch(message);
    if (match != null) {
      final vendor = match.group(1)?.trim();
      if (vendor != null && vendor.length > 1 && !_isGenericWord(vendor)) {
        return vendor;
      }
    }

    return null;
  }

  /// Check if a word is too generic to be a vendor name
  bool _isGenericWord(String word) {
    final genericWords = {
      'a', 'an', 'the', 'your', 'account', 'bank', 'card', 'upi',
      'neft', 'imps', 'rtgs', 'atm', 'pos', 'branch', 'online',
      'mobile', 'net', 'banking', 'transaction', 'txn', 'ref',
    };
    return genericWords.contains(word.toLowerCase().trim());
  }

  Future<void> checkRecentMessages() async {
    try {
      final messages = await telephony.getInboxSms(
        columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
      );

      // Only check last 20 messages to avoid spam
      final recent = messages.take(20);
      for (var message in recent) {
        _processMessage(message.body ?? '');
      }
    } catch (e) {
      // Handle error
    }
  }
}

@pragma('vm:entry-point')
void backgroundMessageHandler(SmsMessage message) {
  // Background message handler
}
