import 'package:flutter/material.dart';

import '../../style/constants/app_colors.dart';

enum SupportTicketStatusEnum {
  all,
  closed,
  resolved,
  pending;

  factory SupportTicketStatusEnum.fromString(String value) {
    switch (value.toLowerCase()) {
      case 'pending':
        return SupportTicketStatusEnum.pending;
      case 'resolved':
        return SupportTicketStatusEnum.resolved;

      default:
        return SupportTicketStatusEnum.closed;
    }
  }
}

extension SupportTicketStatusExt on SupportTicketStatusEnum {
  String get toStatus {
    return switch (this) {
      SupportTicketStatusEnum.closed => 'Closed',
      SupportTicketStatusEnum.pending => 'Pending',
      SupportTicketStatusEnum.resolved => 'Resolved',
      SupportTicketStatusEnum.all => 'All Tickets',
    };
  }

  Color get toColor {
    return switch (this) {
      SupportTicketStatusEnum.closed => AppColors.neutral03,
      SupportTicketStatusEnum.pending => AppColors.semantic03,
      SupportTicketStatusEnum.resolved => AppColors.semantic02,
      SupportTicketStatusEnum.all => AppColors.semantic03,
    };
  }
}

enum ActiveButtonEnum { all, closed, pending, resolved }
