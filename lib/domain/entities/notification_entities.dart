import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:pharmex/core/router/app_routes.dart';

enum NotificationPermissionStatus {
  granted,
  denied,
  unsupported,
}

class NotificationPayload extends Equatable {
  const NotificationPayload({
    this.messageId,
    this.title = '',
    this.body = '',
    this.type = '',
    this.url = '',
  });

  final String? messageId;
  final String title;
  final String body;
  final String type;
  final String url;

  /// Only allows valid HTTPS URLs with a non-empty host.
  bool get hasValidHttpsUrl {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null && uri.scheme == 'https' && uri.host.trim().isNotEmpty;
  }

  /// Stable deduplication key to prevent double navigation for the same notification.
  String get deduplicationKey {
    final id = messageId?.trim() ?? '';
    if (id.isNotEmpty) return 'id:$id';
    return 'content:${title.trim()}|${body.trim()}|${type.trim()}|${url.trim()}';
  }

  /// Resolves an internal AppRoute from the notification type, defaulting to Dashboard.
  String resolveRoute() {
    switch (type.trim().toLowerCase()) {
      case 'medicines':
      case 'medicine':
        return AppRoutes.medicines;
      case 'inventory':
        return AppRoutes.inventory;
      case 'expiry':
      case 'expiry_alert':
        return AppRoutes.expiry;
      case 'pos':
        return AppRoutes.pos;
      case 'sales':
      case 'sales_history':
        return AppRoutes.salesHistory;
      case 'reports':
        return AppRoutes.reports;
      case 'subscription':
      case 'subscriptions':
        return AppRoutes.subscriptions;
      case 'settings':
        return AppRoutes.settings;
      case 'profile':
        return AppRoutes.profile;
      case 'app_update':
      case 'dashboard':
      case 'home':
      default:
        return AppRoutes.dashboard;
    }
  }

  Map<String, dynamic> toJson() => {
        if (messageId != null) 'messageId': messageId,
        'title': title,
        'body': body,
        'type': type,
        'url': url,
      };

  String toJsonString() => jsonEncode(toJson());

  factory NotificationPayload.fromMap(
    Map<String, dynamic> data, {
    String? messageId,
    String? fallbackTitle,
    String? fallbackBody,
  }) {
    return NotificationPayload(
      messageId: messageId ?? data['messageId']?.toString(),
      title: (data['title']?.toString() ?? fallbackTitle ?? '').trim(),
      body: (data['body']?.toString() ?? fallbackBody ?? '').trim(),
      type: (data['type']?.toString() ?? '').trim(),
      url: (data['url']?.toString() ?? '').trim(),
    );
  }

  static NotificationPayload? tryParseJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return NotificationPayload.fromMap(decoded);
      }
    } catch (_) {}
    return null;
  }

  @override
  List<Object?> get props => [messageId, title, body, type, url];
}
