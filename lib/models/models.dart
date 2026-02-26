// lib/models/models.dart

import 'dart:convert';

// ==================== USER MODEL ====================
class UserModel {
  final String id;
  String name;
  String email;
  String passwordHash;
  String companyName;
  String companyAddress;
  String companyPhone;
  String companyLogo;
  DateTime createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
    this.companyName = '',
    this.companyAddress = '',
    this.companyPhone = '',
    this.companyLogo = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'passwordHash': passwordHash,
        'companyName': companyName,
        'companyAddress': companyAddress,
        'companyPhone': companyPhone,
        'companyLogo': companyLogo,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'],
        name: json['name'],
        email: json['email'],
        passwordHash: json['passwordHash'],
        companyName: json['companyName'] ?? '',
        companyAddress: json['companyAddress'] ?? '',
        companyPhone: json['companyPhone'] ?? '',
        companyLogo: json['companyLogo'] ?? '',
        createdAt: DateTime.parse(json['createdAt']),
      );
}

// ==================== CUSTOMER MODEL ====================
class CustomerModel {
  final String id;
  String name;
  String email;
  String phone;
  String address;
  DateTime createdAt;

  CustomerModel({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.address = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CustomerModel.fromJson(Map<String, dynamic> json) => CustomerModel(
        id: json['id'],
        name: json['name'],
        email: json['email'] ?? '',
        phone: json['phone'] ?? '',
        address: json['address'] ?? '',
        createdAt: DateTime.parse(json['createdAt']),
      );
}

// ==================== LINE ITEM MODEL ====================
class LineItem {
  String description;
  int quantity;
  double unitPrice;
  double discountPercent;

  LineItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.discountPercent = 0,
  });

  double get subtotal =>
      quantity * unitPrice * (1 - discountPercent / 100);

  Map<String, dynamic> toJson() => {
        'description': description,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'discountPercent': discountPercent,
      };

  factory LineItem.fromJson(Map<String, dynamic> json) => LineItem(
        description: json['description'],
        quantity: json['quantity'],
        unitPrice: (json['unitPrice'] as num).toDouble(),
        discountPercent: (json['discountPercent'] as num?)?.toDouble() ?? 0,
      );
}

// ==================== QUOTATION STATUS ====================
enum QuotationStatus { draft, sent, accepted, rejected, expired }

extension QuotationStatusX on QuotationStatus {
  String get label {
    switch (this) {
      case QuotationStatus.draft:
        return 'Draft';
      case QuotationStatus.sent:
        return 'Terkirim';
      case QuotationStatus.accepted:
        return 'Diterima';
      case QuotationStatus.rejected:
        return 'Ditolak';
      case QuotationStatus.expired:
        return 'Kadaluarsa';
    }
  }

  String get value => name;
}

// ==================== QUOTATION MODEL ====================
class QuotationModel {
  final String id;
  String number;
  String customerId;
  String customerName;
  List<LineItem> items;
  QuotationStatus status;
  DateTime date;
  DateTime validUntil;
  String notes;
  double taxPercent;
  String? convertedInvoiceId;

  QuotationModel({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.status,
    required this.date,
    required this.validUntil,
    this.notes = '',
    this.taxPercent = 11,
    this.convertedInvoiceId,
  });

  double get subtotal => items.fold(0, (s, i) => s + i.subtotal);
  double get taxAmount => subtotal * taxPercent / 100;
  double get total => subtotal + taxAmount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'customerId': customerId,
        'customerName': customerName,
        'items': items.map((e) => e.toJson()).toList(),
        'status': status.value,
        'date': date.toIso8601String(),
        'validUntil': validUntil.toIso8601String(),
        'notes': notes,
        'taxPercent': taxPercent,
        'convertedInvoiceId': convertedInvoiceId,
      };

  factory QuotationModel.fromJson(Map<String, dynamic> json) => QuotationModel(
        id: json['id'],
        number: json['number'],
        customerId: json['customerId'],
        customerName: json['customerName'],
        items: (json['items'] as List).map((e) => LineItem.fromJson(e)).toList(),
        status: QuotationStatus.values
            .firstWhere((s) => s.value == json['status'],
                orElse: () => QuotationStatus.draft),
        date: DateTime.parse(json['date']),
        validUntil: DateTime.parse(json['validUntil']),
        notes: json['notes'] ?? '',
        taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 11,
        convertedInvoiceId: json['convertedInvoiceId'],
      );
}

// ==================== INVOICE STATUS ====================
enum InvoiceStatus { unpaid, partial, paid, overdue, cancelled }

extension InvoiceStatusX on InvoiceStatus {
  String get label {
    switch (this) {
      case InvoiceStatus.unpaid:
        return 'Belum Lunas';
      case InvoiceStatus.partial:
        return 'Sebagian';
      case InvoiceStatus.paid:
        return 'Lunas';
      case InvoiceStatus.overdue:
        return 'Jatuh Tempo';
      case InvoiceStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  String get value => name;
}

// ==================== PAYMENT MODEL ====================
class PaymentRecord {
  final String id;
  double amount;
  DateTime date;
  String method;
  String notes;

  PaymentRecord({
    required this.id,
    required this.amount,
    required this.date,
    this.method = 'Transfer',
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'date': date.toIso8601String(),
        'method': method,
        'notes': notes,
      };

  factory PaymentRecord.fromJson(Map<String, dynamic> json) => PaymentRecord(
        id: json['id'],
        amount: (json['amount'] as num).toDouble(),
        date: DateTime.parse(json['date']),
        method: json['method'] ?? 'Transfer',
        notes: json['notes'] ?? '',
      );
}

// ==================== INVOICE MODEL ====================
class InvoiceModel {
  final String id;
  String number;
  String customerId;
  String customerName;
  String customerAddress;
  List<LineItem> items;
  InvoiceStatus status;
  DateTime date;
  DateTime dueDate;
  String notes;
  double taxPercent;
  List<PaymentRecord> payments;
  String? fromQuotationId;

  InvoiceModel({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    this.customerAddress = '',
    required this.items,
    required this.status,
    required this.date,
    required this.dueDate,
    this.notes = '',
    this.taxPercent = 11,
    this.payments = const [],
    this.fromQuotationId,
  });

  double get subtotal => items.fold(0, (s, i) => s + i.subtotal);
  double get taxAmount => subtotal * taxPercent / 100;
  double get total => subtotal + taxAmount;
  double get totalPaid => payments.fold(0, (s, p) => s + p.amount);
  double get remaining => total - totalPaid;

  InvoiceStatus get computedStatus {
    if (status == InvoiceStatus.cancelled) return InvoiceStatus.cancelled;
    if (totalPaid >= total) return InvoiceStatus.paid;
    if (totalPaid > 0) return InvoiceStatus.partial;
    if (DateTime.now().isAfter(dueDate)) return InvoiceStatus.overdue;
    return InvoiceStatus.unpaid;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'customerId': customerId,
        'customerName': customerName,
        'customerAddress': customerAddress,
        'items': items.map((e) => e.toJson()).toList(),
        'status': status.value,
        'date': date.toIso8601String(),
        'dueDate': dueDate.toIso8601String(),
        'notes': notes,
        'taxPercent': taxPercent,
        'payments': payments.map((e) => e.toJson()).toList(),
        'fromQuotationId': fromQuotationId,
      };

  factory InvoiceModel.fromJson(Map<String, dynamic> json) => InvoiceModel(
        id: json['id'],
        number: json['number'],
        customerId: json['customerId'],
        customerName: json['customerName'],
        customerAddress: json['customerAddress'] ?? '',
        items: (json['items'] as List).map((e) => LineItem.fromJson(e)).toList(),
        status: InvoiceStatus.values
            .firstWhere((s) => s.value == json['status'],
                orElse: () => InvoiceStatus.unpaid),
        date: DateTime.parse(json['date']),
        dueDate: DateTime.parse(json['dueDate']),
        notes: json['notes'] ?? '',
        taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 11,
        payments: json['payments'] != null
            ? (json['payments'] as List)
                .map((e) => PaymentRecord.fromJson(e))
                .toList()
            : [],
        fromQuotationId: json['fromQuotationId'],
      );
}
