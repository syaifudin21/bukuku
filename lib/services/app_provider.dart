// lib/services/app_provider.dart

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/models.dart';
import 'storage_service.dart';

class AppProvider extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final _uuid = const Uuid();

  UserModel? _currentUser;
  List<CustomerModel> _customers = [];
  List<QuotationModel> _quotations = [];
  List<InvoiceModel> _invoices = [];
  bool _loading = false;

  UserModel? get currentUser => _currentUser;
  List<CustomerModel> get customers => _customers;
  List<QuotationModel> get quotations => _quotations;
  List<InvoiceModel> get invoices => _invoices;
  bool get loading => _loading;
  bool get isLoggedIn => _currentUser != null;

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    _currentUser = await _storage.getCurrentUser();
    if (_currentUser != null) await loadData();
    _loading = false;
    notifyListeners();
  }

  Future<void> loadData() async {
    _customers = await _storage.getCustomers();
    _quotations = await _storage.getQuotations();
    _invoices = await _storage.getInvoices();
    notifyListeners();
  }

  // ---- Auth ----
  Future<String?> register(String name, String email, String password, String companyName) async {
    final users = await _storage.getUsers();
    if (users.any((u) => u.email.toLowerCase() == email.toLowerCase())) {
      return 'Email sudah terdaftar';
    }
    final user = UserModel(
      id: _uuid.v4(),
      name: name,
      email: email,
      passwordHash: _hashPassword(password),
      companyName: companyName,
      createdAt: DateTime.now(),
    );
    await _storage.saveUser(user);
    await _storage.setCurrentUser(user);
    _currentUser = user;
    await loadData();
    return null;
  }

  Future<String?> login(String email, String password) async {
    final users = await _storage.getUsers();
    final hash = _hashPassword(password);
    final user = users.where((u) =>
        u.email.toLowerCase() == email.toLowerCase() &&
        u.passwordHash == hash).firstOrNull;
    if (user == null) return 'Email atau password salah';
    await _storage.setCurrentUser(user);
    _currentUser = user;
    await loadData();
    return null;
  }

  Future<void> logout() async {
    await _storage.setCurrentUser(null);
    _currentUser = null;
    _customers = [];
    _quotations = [];
    _invoices = [];
    notifyListeners();
  }

  Future<void> updateProfile(UserModel updated) async {
    await _storage.saveUser(updated);
    await _storage.setCurrentUser(updated);
    _currentUser = updated;
    notifyListeners();
  }

  // ---- Customers ----
  Future<CustomerModel> addCustomer({
    required String name,
    String email = '',
    String phone = '',
    String address = '',
  }) async {
    final c = CustomerModel(
      id: _uuid.v4(),
      name: name,
      email: email,
      phone: phone,
      address: address,
      createdAt: DateTime.now(),
    );
    await _storage.saveCustomer(c);
    _customers.add(c);
    notifyListeners();
    return c;
  }

  Future<void> updateCustomer(CustomerModel c) async {
    await _storage.saveCustomer(c);
    final idx = _customers.indexWhere((x) => x.id == c.id);
    if (idx >= 0) _customers[idx] = c;
    notifyListeners();
  }

  Future<void> deleteCustomer(String id) async {
    await _storage.deleteCustomer(id);
    _customers.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ---- Quotations ----
  Future<QuotationModel> addQuotation({
    required String customerId,
    required String customerName,
    required List<LineItem> items,
    required DateTime validUntil,
    String notes = '',
    double taxPercent = 11,
  }) async {
    final n = await _storage.nextQuotationNumber();
    final q = QuotationModel(
      id: _uuid.v4(),
      number: 'PW-${DateTime.now().year}-${n.toString().padLeft(4, '0')}',
      customerId: customerId,
      customerName: customerName,
      items: items,
      status: QuotationStatus.draft,
      date: DateTime.now(),
      validUntil: validUntil,
      notes: notes,
      taxPercent: taxPercent,
    );
    await _storage.saveQuotation(q);
    _quotations.insert(0, q);
    notifyListeners();
    return q;
  }

  Future<void> updateQuotation(QuotationModel q) async {
    await _storage.saveQuotation(q);
    final idx = _quotations.indexWhere((x) => x.id == q.id);
    if (idx >= 0) _quotations[idx] = q;
    notifyListeners();
  }

  Future<void> deleteQuotation(String id) async {
    await _storage.deleteQuotation(id);
    _quotations.removeWhere((q) => q.id == id);
    notifyListeners();
  }

  // ---- Convert Quotation to Invoice ----
  Future<InvoiceModel> convertToInvoice(QuotationModel q, DateTime dueDate) async {
    final n = await _storage.nextInvoiceNumber();
    final inv = InvoiceModel(
      id: _uuid.v4(),
      number: 'INV-${DateTime.now().year}-${n.toString().padLeft(4, '0')}',
      customerId: q.customerId,
      customerName: q.customerName,
      items: q.items,
      status: InvoiceStatus.unpaid,
      date: DateTime.now(),
      dueDate: dueDate,
      notes: q.notes,
      taxPercent: q.taxPercent,
      fromQuotationId: q.id,
    );
    await _storage.saveInvoice(inv);
    _invoices.insert(0, inv);
    q.status = QuotationStatus.accepted;
    q.convertedInvoiceId = inv.id;
    await _storage.saveQuotation(q);
    final idx = _quotations.indexWhere((x) => x.id == q.id);
    if (idx >= 0) _quotations[idx] = q;
    notifyListeners();
    return inv;
  }

  // ---- Invoices ----
  Future<InvoiceModel> addInvoice({
    required String customerId,
    required String customerName,
    String customerAddress = '',
    required List<LineItem> items,
    required DateTime dueDate,
    String notes = '',
    double taxPercent = 11,
  }) async {
    final n = await _storage.nextInvoiceNumber();
    final inv = InvoiceModel(
      id: _uuid.v4(),
      number: 'INV-${DateTime.now().year}-${n.toString().padLeft(4, '0')}',
      customerId: customerId,
      customerName: customerName,
      customerAddress: customerAddress,
      items: items,
      status: InvoiceStatus.unpaid,
      date: DateTime.now(),
      dueDate: dueDate,
      notes: notes,
      taxPercent: taxPercent,
    );
    await _storage.saveInvoice(inv);
    _invoices.insert(0, inv);
    notifyListeners();
    return inv;
  }

  Future<void> updateInvoice(InvoiceModel inv) async {
    await _storage.saveInvoice(inv);
    final idx = _invoices.indexWhere((x) => x.id == inv.id);
    if (idx >= 0) _invoices[idx] = inv;
    notifyListeners();
  }

  Future<void> deleteInvoice(String id) async {
    await _storage.deleteInvoice(id);
    _invoices.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  Future<void> addPayment(InvoiceModel inv, PaymentRecord payment) async {
    inv.payments.add(payment);
    await _storage.saveInvoice(inv);
    final idx = _invoices.indexWhere((x) => x.id == inv.id);
    if (idx >= 0) _invoices[idx] = inv;
    notifyListeners();
  }

  // ---- Monthly Stats ----
  Map<String, dynamic> getMonthlyStats(int year, int month) {
    final monthInvoices = _invoices.where((inv) =>
        inv.date.year == year && inv.date.month == month).toList();

    double totalRevenue = 0;
    double totalPaid = 0;
    double totalUnpaid = 0;
    int paidCount = 0;
    int unpaidCount = 0;
    int overdueCount = 0;

    for (final inv in monthInvoices) {
      totalRevenue += inv.total;
      totalPaid += inv.totalPaid;
      totalUnpaid += inv.remaining;
      final s = inv.computedStatus;
      if (s == InvoiceStatus.paid) paidCount++;
      else if (s == InvoiceStatus.overdue) overdueCount++;
      else unpaidCount++;
    }

    final monthPayments = <PaymentRecord>[];
    for (final inv in _invoices) {
      for (final p in inv.payments) {
        if (p.date.year == year && p.date.month == month) {
          monthPayments.add(p);
        }
      }
    }
    final totalCollected = monthPayments.fold(0.0, (s, p) => s + p.amount);

    return {
      'invoiceCount': monthInvoices.length,
      'totalRevenue': totalRevenue,
      'totalPaid': totalPaid,
      'totalUnpaid': totalUnpaid,
      'totalCollected': totalCollected,
      'paidCount': paidCount,
      'unpaidCount': unpaidCount,
      'overdueCount': overdueCount,
      'invoices': monthInvoices,
    };
  }

  List<Map<String, dynamic>> getYearlyMonthlyData(int year) {
    return List.generate(12, (i) {
      final stats = getMonthlyStats(year, i + 1);
      return {
        'month': i + 1,
        'revenue': stats['totalRevenue'],
        'collected': stats['totalCollected'],
      };
    });
  }

  // ---- Export / Import ----
  Future<Map<String, dynamic>> exportData() async {
    return _storage.exportAll();
  }

  Future<void> importData(Map<String, dynamic> data) async {
    await _storage.importAll(data);
    await loadData();
  }
}
