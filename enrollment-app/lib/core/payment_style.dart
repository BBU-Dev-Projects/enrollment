import 'package:flutter/material.dart';

import 'app_colors.dart';

const _okColor = AppColors.ink;
const _badColor = AppColors.error;

/// Icon, color and label for a payment status.
({IconData icon, Color color, String label}) paymentStatusStyle(
  String status,
) => switch (status) {
  'verified' => (
    icon: Icons.check_circle_rounded,
    color: _okColor,
    label: 'Verified',
  ),
  'rejected' => (
    icon: Icons.cancel_rounded,
    color: _badColor,
    label: 'Rejected',
  ),
  _ => (
    icon: Icons.hourglass_top_rounded,
    color: AppColors.muted,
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
