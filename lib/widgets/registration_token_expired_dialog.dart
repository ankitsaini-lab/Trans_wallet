import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/products/Recharge%20and%20Bills/theme.dart';
import 'package:transwallet/services/auth_service.dart';

bool _isRegistrationTokenDialogOpen = false;

/// Returns true if an API response indicates the registration token is invalid or expired.
bool isRegistrationTokenErrorResponse(
  Response response, [
  dynamic parsedBody,
]) {
  if (response.statusCode == 401) {
    return true;
  }

  final dynamic body = parsedBody ?? response.body;
  final StringBuffer textBuf = StringBuffer();

  if (body is Map) {
    for (final key in [
      'code',
      'errorCode',
      'status',
      'message',
      'error',
      'errors',
      'exception',
    ]) {
      final val = body[key];
      if (val != null) {
        textBuf.write(' ${val.toString()}');
      }
    }
    final data = body['data'];
    if (data is Map) {
      for (final key in ['code', 'errorCode', 'status', 'message', 'error']) {
        final val = data[key];
        if (val != null) {
          textBuf.write(' ${val.toString()}');
        }
      }
    }
  } else if (body != null) {
    textBuf.write(' ${body.toString()}');
  }

  if (response.statusText != null && response.statusText!.isNotEmpty) {
    textBuf.write(' ${response.statusText!}');
  }

  final combined = textBuf.toString().toLowerCase();
  if (combined.trim().isEmpty) return false;

  return combined.contains('registration token') ||
      combined.contains('token expired') ||
      combined.contains('token has expired') ||
      combined.contains('token is expired') ||
      combined.contains('expired token') ||
      combined.contains('invalid token') ||
      combined.contains('token invalid') ||
      combined.contains('token is invalid') ||
      combined.contains('token_expired') ||
      combined.contains('invalid_token') ||
      combined.contains('token_invalid') ||
      combined.contains('registration_token_expired') ||
      combined.contains('registration_token_invalid') ||
      combined.contains('registration session expired') ||
      combined.contains('unauthorized');
}

/// Clears registration session state and redirects the user to the login screen.
Future<void> _redirectToLoginFromExpiredRegistration() async {
  if (Get.isRegistered<AuthService>()) {
    await AuthService.to.logout(navigateToLogin: true);
    return;
  }

  final box = GetStorage();
  for (final key in [
    'registrationToken',
    'registration_token',
    'pan_verify_registration_token',
    'registration_in_progress',
    'registration_flow',
    'otpFlow',
    'accessToken',
    'token',
    'refreshToken',
    'refresh_token',
    'is_logged_in',
  ]) {
    await box.remove(key);
  }
  Get.offAllNamed('/login_singupview');
}

/// Shows a non-dismissible popup when the registration token is invalid or expired,
/// with an OK button that redirects the user back to the login screen.
Future<void> showRegistrationTokenExpiredDialog({String? message}) async {
  if (_isRegistrationTokenDialogOpen) return;

  final String resolvedMessage =
      (message != null && message.trim().isNotEmpty)
          ? message.trim()
          : 'Your registration token is invalid or has expired. Please log in again.';

  if (Get.context == null) {
    await _redirectToLoginFromExpiredRegistration();
    return;
  }

  _isRegistrationTokenDialogOpen = true;
  FocusManager.instance.primaryFocus?.unfocus();

  try {
    await Get.dialog<void>(
      PopScope(
        canPop: false,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: Colors.white,
          elevation: 10,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 24.0,
            ),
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
                      Icons.lock_clock_rounded,
                      color: primaryRed,
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Session Expired',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  resolvedMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (Get.isDialogOpen ?? false) {
                        Get.back();
                      }
                      await _redirectToLoginFromExpiredRegistration();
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
                      'OK',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
      barrierColor: Colors.black54,
    );
  } finally {
    _isRegistrationTokenDialogOpen = false;
  }
}
