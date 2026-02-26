// lib/services/storage_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const _usersKey = 'users';
  static const _customersKey = 'customers';
  static const _quotationsKey = 'quotations';
  static const _invoicesKey = 'invoices';
  static const _currentUserKey = 'currentUser';
  static const _quotationCounterKey = 'quotationCounter';
  static const _invoiceCounterKey = 'invoiceCounter';

  // ---- Users ----
  Future<List<UserModel>> getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => UserModel.fromJson(e)).toList();
  }

  Future<void> saveUser(UserModel user) async {
    final users = await getUsers();
    final idx = users.indexWhere((u) => u.id == user.id);
    if (idx >= 0) users[idx] = user;
    else users.add(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users.map((e) => e.toJson()).toList()));
  }

  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_currentUserKey);
    if (raw == null) return null;
    return UserModel.fromJson(jsonDecode(raw));
  }

  Future<void> setCurrentUser(UserModel? user) async {
    final prefs = await SharedPreferences.getInstance();
    if (user == null) {
      await prefs.remove(_currentUserKey);
    } else {
      await prefs.setString(_currentUserKey, jsonEncode(user.toJson()));
    }
  }

  // ---- Customers ----
  Future<List<CustomerModel>> getCustomers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customersKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => CustomerModel.fromJson(e)).toList();
  }

  Future<void> saveCustomer(CustomerModel customer) async {
    final list = await getCustomers();
    final idx = list.indexWhere((c) => c.id == customer.id);
    if (idx >= 0) list[idx] = customer;
    else list.add(customer);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customersKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<void> deleteCustomer(String id) async {
    final list = await getCustomers();
    list.removeWhere((c) => c.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customersKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  // ---- Quotations ----
  Future<List<QuotationModel>> getQuotations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_quotationsKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => QuotationModel.fromJson(e)).toList();
  }

  Future<void> saveQuotation(QuotationModel q) async {
    final list = await getQuotations();
    final idx = list.indexWhere((x) => x.id == q.id);
    if (idx >= 0) list[idx] = q;
    else list.add(q);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quotationsKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<void> deleteQuotation(String id) async {
    final list = await getQuotations();
    list.removeWhere((q) => q.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quotationsKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<int> nextQuotationNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final n = (prefs.getInt(_quotationCounterKey) ?? 0) + 1;
    await prefs.setInt(_quotationCounterKey, n);
    return n;
  }

  // ---- Invoices ----
  Future<List<InvoiceModel>> getInvoices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_invoicesKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => InvoiceModel.fromJson(e)).toList();
  }

  Future<void> saveInvoice(InvoiceModel inv) async {
    final list = await getInvoices();
    final idx = list.indexWhere((x) => x.id == inv.id);
    if (idx >= 0) list[idx] = inv;
    else list.add(inv);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_invoicesKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<void> deleteInvoice(String id) async {
    final list = await getInvoices();
    list.removeWhere((i) => i.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_invoicesKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<int> nextInvoiceNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final n = (prefs.getInt(_invoiceCounterKey) ?? 0) + 1;
    await prefs.setInt(_invoiceCounterKey, n);
    return n;
  }

  // ---- Export / Import ----
  Future<Map<String, dynamic>> exportAll() async {
    return {
      'users': (await getUsers()).map((e) => e.toJson()).toList(),
      'customers': (await getCustomers()).map((e) => e.toJson()).toList(),
      'quotations': (await getQuotations()).map((e) => e.toJson()).toList(),
      'invoices': (await getInvoices()).map((e) => e.toJson()).toList(),
      'exportedAt': DateTime.now().toIso8601String(),
      'version': '1.0',
    };
  }

  Future<void> importAll(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (data['users'] != null) {
      await prefs.setString(_usersKey, jsonEncode(data['users']));
    }
    if (data['customers'] != null) {
      await prefs.setString(_customersKey, jsonEncode(data['customers']));
    }
    if (data['quotations'] != null) {
      await prefs.setString(_quotationsKey, jsonEncode(data['quotations']));
    }
    if (data['invoices'] != null) {
      await prefs.setString(_invoicesKey, jsonEncode(data['invoices']));
    }
  }
}
