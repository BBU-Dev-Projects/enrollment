import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Icon, color and label for a payment status. Pass [method] so a failed ABA
/// checkout reads "Not completed" instead of looking like the school rejected it.
({IconData icon, Color color, String label}) paymentStatusStyle(
  String status, {
  String? method,
}) => switch (status) {
  'rejected' when method == 'aba_payway' => (
    icon: Icons.remove_circle_outline_rounded,
    color: AppColors.error,
    label: 'Not completed',
  ),
  'cancelled' => (
    icon: Icons.block_rounded,
    color: AppColors.muted,
    label: 'Cancelled',
  ),
  'verified' => (
    icon: Icons.check_circle_rounded,
    color: AppColors.success,
    label: 'Verified',
  ),
  'rejected' => (
    icon: Icons.cancel_rounded,
    color: AppColors.error,
    label: 'Rejected',
  ),
  _ => (
    icon: Icons.hourglass_top_rounded,
    color: AppColors.warning,
    label: 'Pending',
  ),
};

/// Icon, color and label for a payment method.
({IconData icon, Color color, String label}) paymentMethodStyle(
  String method,
) => switch (method) {
  'aba_payway' => (
    icon: Icons.account_balance_rounded,
    color: AppColors.muted,
    label: 'ABA PayWay',
  ),
  'aba' => (
    icon: Icons.account_balance_rounded,
    color: AppColors.muted,
    label: 'ABA',
  ),
  'acleda' => (
    icon: Icons.account_balance_wallet_rounded,
    color: AppColors.muted,
    label: 'ACLEDA',
  ),
  'wing' => (
    icon: Icons.phone_android_rounded,
    color: AppColors.muted,
    label: 'Wing',
  ),
  _ => (icon: Icons.payments_rounded, color: AppColors.muted, label: 'Cash'),
};
