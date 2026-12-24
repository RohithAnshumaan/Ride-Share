class WalletResponse {
  final String walletId;
  final String userId;
  final double balance;
  final List<PaymentMethod> paymentMethods;
  final bool autoReloadEnabled;
  final double? autoReloadThreshold;
  final double? autoReloadAmount;
  final bool bankLinked;
  final String createdAt;
  final String updatedAt;

  WalletResponse({
    required this.walletId,
    required this.userId,
    required this.balance,
    required this.paymentMethods,
    required this.autoReloadEnabled,
    this.autoReloadThreshold,
    this.autoReloadAmount,
    required this.bankLinked,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WalletResponse.fromJson(Map<String, dynamic> json) {
    return WalletResponse(
      walletId: json['walletId'] as String,
      userId: json['userId'] as String,
      balance: (json['balance'] as num).toDouble(),
      paymentMethods: (json['paymentMethods'] as List)
          .map((pm) => PaymentMethod.fromJson(pm))
          .toList(),
      autoReloadEnabled: json['autoReloadEnabled'] as bool,
      autoReloadThreshold: json['autoReloadThreshold'] != null
          ? (json['autoReloadThreshold'] as num).toDouble()
          : null,
      autoReloadAmount: json['autoReloadAmount'] != null
          ? (json['autoReloadAmount'] as num).toDouble()
          : null,
      bankLinked: json['bankLinked'] as bool,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'walletId': walletId,
      'userId': userId,
      'balance': balance,
      'paymentMethods': paymentMethods.map((pm) => pm.toJson()).toList(),
      'autoReloadEnabled': autoReloadEnabled,
      if (autoReloadThreshold != null)
        'autoReloadThreshold': autoReloadThreshold,
      if (autoReloadAmount != null) 'autoReloadAmount': autoReloadAmount,
      'bankLinked': bankLinked,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

class PaymentMethod {
  final String methodId;
  final String methodType; // CREDIT_CARD, BANK_ACCOUNT, UPI
  final String maskedIdentifier;
  final bool isPrimary;

  PaymentMethod({
    required this.methodId,
    required this.methodType,
    required this.maskedIdentifier,
    required this.isPrimary,
  });

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      methodId: json['methodId'] as String,
      methodType: json['methodType'] as String,
      maskedIdentifier: json['maskedIdentifier'] as String,
      isPrimary:
          json['primary'] as bool, // Backend uses 'primary' not 'isPrimary'
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'methodId': methodId,
      'methodType': methodType,
      'maskedIdentifier': maskedIdentifier,
      'isPrimary': isPrimary,
    };
  }
}
