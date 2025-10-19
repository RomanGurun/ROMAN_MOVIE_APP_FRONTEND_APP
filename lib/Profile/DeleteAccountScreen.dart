import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:movie_app/Screens/Introduction%20Screen/IntroductionScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'DeleteAccountScreen.dart';

class DeleteAccountButton extends StatefulWidget {
  const DeleteAccountButton({Key? key}) : super(key: key);

  @override
  State<DeleteAccountButton> createState() => _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends State<DeleteAccountButton> {
  bool _isDeleting = false; // ✅ state variable

  /// 🔹 Confirm before asking password
  Future<bool> _confirmDeleteDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: const Text(
            "Are you sure you want to delete your account? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    ) ??
        false;
  }

  /// 🔹 Ask password
  Future<String?> _askPasswordDialog(BuildContext context) async {
    final TextEditingController _passwordController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Re-enter Password"),
        content: TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: "Password",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, _passwordController.text);
            },
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(170, 40),
        ),
        onPressed: _isDeleting
            ? null
            : () async {
          bool confirm = await _confirmDeleteDialog(context);
          if (!confirm) return;

          setState(() => _isDeleting = true);
          try {
            SharedPreferences prefs =
            await SharedPreferences.getInstance();
            await prefs.clear();

            User? user = FirebaseAuth.instance.currentUser;

            if (user != null) {
              try {
                // Try deleting directly
                await user.delete();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text("Account deleted successfully ✅")),
                );

                Get.offAll(() => const IntroductionPage());
              } on FirebaseAuthException catch (e) {
                if (e.code == 'requires-recent-login') {
                  // Need reauthentication
                  String? password = await _askPasswordDialog(context);

                  if (password != null && password.isNotEmpty) {
                    try {
                      AuthCredential credential =
                      EmailAuthProvider.credential(
                        email: user.email!,
                        password: password,
                      );

                      await user.reauthenticateWithCredential(credential);
                      await user.delete();

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                "Account deleted successfully ✅")),
                      );
                      Get.offAll(() => const IntroductionPage());
                    } catch (_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Reauthentication failed ❌")),
                      );
                    }
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error: ${e.message}")),
                  );
                }
              }
            }
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error: $e")),
            );
          } finally {
            setState(() => _isDeleting = false);
          }
        },
        child: _isDeleting
            ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
            : const Center(child: Text('Delete Account')),
      ),
    );
  }
}

