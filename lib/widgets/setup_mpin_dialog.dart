import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/products/Recharge%20and%20Bills/theme.dart';
import 'package:transwallet/widgets/app_snackbar.dart';

/// Helper to check whether MPIN is set up for the current user
bool get isUserMpinConfigured {
  final box = GetStorage();
  return (box.read<bool>('mpin_set') == true) ||
      (box.read<bool>('has_mpin') == true) ||
      (box.read<bool>('is_mpin_set') == true);
}

/// Centralized prompt dialog alerting the user that MPIN setup is required.
/// Displays an actionable dialog that directs the user to /create_mpin.
Future<void> showSetupMpinPrompt({String? action}) async {
  if (Get.context == null) {
    AppSnackbar.warning("Please set up your 4-digit MPIN first.");
    Get.toNamed('/create_mpin');
    return;
  }

  // Dismiss keyboard if open
  FocusManager.instance.primaryFocus?.unfocus();

  await Get.dialog<void>(
    Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      backgroundColor: Colors.white,
      elevation: 10,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: lightprimaryred,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.lock_reset_rounded,
                  color: primaryRed,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              "Set Up MPIN First",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              action != null && action.isNotEmpty
                  ? "You haven't set up your 4-digit MPIN yet. Please set up your MPIN first to $action."
                  : "You haven't set up your 4-digit MPIN yet. Please set up your MPIN first to perform this action.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Get.back(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      "Cancel",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Get.back();
                      Get.toNamed('/create_mpin');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text(
                      "Set Up MPIN",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    barrierDismissible: true,
  );
}
