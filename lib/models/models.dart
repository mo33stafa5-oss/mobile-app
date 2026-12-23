import 'package:cloud_firestore/cloud_firestore.dart';

int _int(dynamic v) => v is num ? v.toInt() : 0;
DateTime _date(dynamic v) => v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);

/// users/{uid}
class AppUser {
  final String uid;
  final String name;
  final String phone;
  final String role; // donor | admin
  const AppUser({required this.uid, required this.name, required this.phone, required this.role});

  bool get isAdmin => role == 'admin';

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
        uid: uid,
        name: (m['name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        role: (m['role'] ?? 'donor') as String,
      );
}

/// campaigns/{id}
class Campaign {
  final String id;
  final String title;
  final String story;
  final String imageUrl;
  final int goalAmount;
  final int raisedAmount;
  final String status; // active | closed
  final String category; // one of kCampaignCategories
  final DateTime createdAt;
  const Campaign({
    required this.id,
    required this.title,
    required this.story,
    required this.imageUrl,
    required this.goalAmount,
    required this.raisedAmount,
    required this.status,
    required this.category,
    required this.createdAt,
  });

  bool get isActive => status == 'active';
  int get remaining => (goalAmount - raisedAmount).clamp(0, 1 << 31);

  /// 0..1, safe when goal is 0 or raised exceeds goal.
  double get progress {
    if (goalAmount <= 0) return 0;
    return (raisedAmount / goalAmount).clamp(0.0, 1.0);
  }

  factory Campaign.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Campaign(
      id: d.id,
      title: (m['title'] ?? '') as String,
      story: (m['story'] ?? '') as String,
      imageUrl: (m['imageUrl'] ?? '') as String,
      goalAmount: _int(m['goalAmount']),
      raisedAmount: _int(m['raisedAmount']),
      status: (m['status'] ?? 'active') as String,
      category: (m['category'] ?? 'other') as String,
      createdAt: _date(m['createdAt']),
    );
  }
}

/// Campaign categories (stored in campaigns.category). Labels live in l10n as 'cat_<id>'.
const kCampaignCategories = ['winter', 'ramadan', 'summer', 'sponsorship', 'treatment', 'education', 'other'];

/// donations/{id}
class Donation {
  final String id;
  final String campaignId;
  final String campaignTitle;
  final String donorId;
  final String donorName;
  final int amount;
  final String method; // vodafone | instapay
  final String receiptUrl;
  final String status; // pending | confirmed | rejected
  final DateTime createdAt;
  const Donation({
    required this.id,
    required this.campaignId,
    required this.campaignTitle,
    required this.donorId,
    required this.donorName,
    required this.amount,
    required this.method,
    required this.receiptUrl,
    required this.status,
    required this.createdAt,
  });

  factory Donation.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Donation(
      id: d.id,
      campaignId: (m['campaignId'] ?? '') as String,
      campaignTitle: (m['campaignTitle'] ?? '') as String,
      donorId: (m['donorId'] ?? '') as String,
      donorName: (m['donorName'] ?? '') as String,
      amount: _int(m['amount']),
      method: (m['method'] ?? '') as String,
      receiptUrl: (m['receiptUrl'] ?? '') as String,
      status: (m['status'] ?? 'pending') as String,
      createdAt: _date(m['createdAt']),
    );
  }
}

/// expenses/{id}
class Expense {
  final String id;
  final String campaignId;
  final String title;
  final int amount;
  final String receiptUrl;
  final DateTime createdAt;
  const Expense({
    required this.id,
    required this.campaignId,
    required this.title,
    required this.amount,
    required this.receiptUrl,
    required this.createdAt,
  });

  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Expense(
      id: d.id,
      campaignId: (m['campaignId'] ?? '') as String,
      title: (m['title'] ?? '') as String,
      amount: _int(m['amount']),
      receiptUrl: (m['receiptUrl'] ?? '') as String,
      createdAt: _date(m['createdAt']),
    );
  }
}

/// Totals for the transparency screen.
class Totals {
  final int raised;
  final int spent;
  const Totals({required this.raised, required this.spent});
  int get remaining => raised - spent;
  double get spentRatio => raised <= 0 ? 0 : (spent / raised).clamp(0.0, 1.0);
}
