import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';

final _db = FirebaseFirestore.instance;

/// Images are stored inside the Firestore document as a data URL (no Firebase Storage needed).
/// pickImage() already shrinks them; this guards the 1 MB document limit.
const _maxImageBytes = 600 * 1024;

Future<String> _upload(String path, File file) async {
  final bytes = await file.readAsBytes();
  if (bytes.length > _maxImageBytes) {
    throw StateError('image-too-large');
  }
  return 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

/// Read-only campaigns for donors.
class CampaignsRepository {
  /// Active campaigns, newest first.
  Stream<List<Campaign>> watchActive() => _db
      .collection('campaigns')
      .where('status', isEqualTo: 'active')
      .snapshots()
      .map((s) => s.docs.map(Campaign.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  /// All campaigns (active and closed) - used by the transparency report.
  Stream<List<Campaign>> watchAll() => _db.collection('campaigns').snapshots().map(
      (s) => s.docs.map(Campaign.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  Stream<Campaign?> watchOne(String id) => _db
      .collection('campaigns')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Campaign.fromDoc(d) : null);
}

/// Admin: create / edit / delete campaigns, and read all of them.
class CampaignsAdminRepository {
  Stream<List<Campaign>> watchAll() => _db.collection('campaigns').snapshots().map(
      (s) => s.docs.map(Campaign.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  /// Creates a campaign (id == null) or updates an existing one.
  /// raisedAmount is never touched on update - only confirm() changes it.
  Future<void> save({
    String? id,
    required String title,
    required String story,
    required int goalAmount,
    required bool active,
    required String category,
    File? image,
  }) async {
    final ref = id == null ? _db.collection('campaigns').doc() : _db.collection('campaigns').doc(id);
    String? imageUrl;
    if (image != null) imageUrl = await _upload('campaigns/${ref.id}.jpg', image);
    final data = <String, dynamic>{
      'title': title,
      'story': story,
      'goalAmount': goalAmount,
      'status': active ? 'active' : 'closed',
      'category': category,
      if (imageUrl != null) 'imageUrl': imageUrl,
    };
    if (id == null) {
      await ref.set({
        ...data,
        'imageUrl': imageUrl ?? '',
        'raisedAmount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.update(data);
    }
  }

  Future<void> delete(String id) => _db.collection('campaigns').doc(id).delete();
}

class DonationsRepository {
  Future<void> create({
    required Campaign campaign,
    required String donorId,
    required String donorName,
    required int amount,
    required String method,
    required File receipt,
  }) async {
    final ref = _db.collection('donations').doc();
    final url = await _upload('receipts/$donorId/${ref.id}.jpg', receipt);
    await ref.set({
      'campaignId': campaign.id,
      'campaignTitle': campaign.title,
      'donorId': donorId,
      'donorName': donorName,
      'amount': amount,
      'method': method,
      'receiptUrl': url,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Only the current donor's donations.
  Stream<List<Donation>> watchMine(String uid) => _db
      .collection('donations')
      .where('donorId', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(Donation.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
}

/// The ONLY place that changes a donation status.
class DonationsAdminRepository {
  Stream<List<Donation>> watchPending() => _db
      .collection('donations')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs.map(Donation.fromDoc).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)));

  /// One transaction: status -> confirmed AND raisedAmount += amount.
  /// Does nothing if the donation is not pending (no double counting).
  Future<void> confirm(String donationId) async {
    final dRef = _db.collection('donations').doc(donationId);
    await _db.runTransaction((tx) async {
      final d = await tx.get(dRef);
      final m = d.data();
      if (m == null || m['status'] != 'pending') return;
      final cRef = _db.collection('campaigns').doc(m['campaignId'] as String);
      final c = await tx.get(cRef);
      if (!c.exists) throw StateError('campaign-missing');
      final amount = (m['amount'] as num).toInt();
      tx.update(dRef, {'status': 'confirmed'});
      tx.update(cRef, {'raisedAmount': FieldValue.increment(amount)});
    });
  }

  /// Status only - the total is not touched.
  Future<void> reject(String donationId) async {
    final dRef = _db.collection('donations').doc(donationId);
    await _db.runTransaction((tx) async {
      final d = await tx.get(dRef);
      if (d.data()?['status'] != 'pending') return;
      tx.update(dRef, {'status': 'rejected'});
    });
  }
}

class ExpensesRepository {
  Future<void> add({
    required String campaignId,
    required String title,
    required int amount,
    File? receipt,
  }) async {
    final ref = _db.collection('expenses').doc();
    final url = receipt == null ? '' : await _upload('expenses/${ref.id}.jpg', receipt);
    await ref.set({
      'campaignId': campaignId,
      'title': title,
      'amount': amount,
      'receiptUrl': url,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// All expenses, or those of one campaign.
  Stream<List<Expense>> watch({String? campaignId}) {
    Query<Map<String, dynamic>> q = _db.collection('expenses');
    if (campaignId != null) q = q.where('campaignId', isEqualTo: campaignId);
    return q.snapshots().map((s) => s.docs.map(Expense.fromDoc).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }
}

/// Read-only totals: raised (confirmed only, from campaigns), spent, remaining.
class TransparencyRepository {
  Stream<Totals> totals() {
    return _db.collection('campaigns').snapshots().asyncExpand((cs) {
      final raised = cs.docs.fold<int>(0, (a, d) => a + ((d.data()['raisedAmount'] as num?)?.toInt() ?? 0));
      return _db.collection('expenses').snapshots().map((es) {
        final spent = es.docs.fold<int>(0, (a, d) => a + ((d.data()['amount'] as num?)?.toInt() ?? 0));
        return Totals(raised: raised, spent: spent);
      });
    });
  }
}
