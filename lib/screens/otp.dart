// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'user_info.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'home.dart';
//
// class OTPScreen extends StatefulWidget {
//   final String phone;
//
//   const OTPScreen({super.key, required this.phone});
//
//   @override
//   State<OTPScreen> createState() => _OTPScreenState();
// }
//
// class _OTPScreenState extends State<OTPScreen> {
//
//   final TextEditingController otpController = TextEditingController();
//   String verificationId = "";
//
//   @override
//   void initState() {
//     super.initState();
//     sendOTP();
//   }
//
//   void sendOTP() async {
//     await FirebaseAuth.instance.verifyPhoneNumber(
//       phoneNumber: widget.phone,
//
//       verificationCompleted: (PhoneAuthCredential credential) async {
//         await FirebaseAuth.instance.signInWithCredential(credential);
//       },
//
//       verificationFailed: (FirebaseAuthException e) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text(e.message ?? "Verification Failed")),
//         );
//       },
//
//       codeSent: (String verId, int? resendToken) {
//         setState(() {
//           verificationId = verId;
//         });
//       },
//
//       codeAutoRetrievalTimeout: (String verId) {},
//     );
//   }
//
//   void verifyOTP() async {
//     try {
//       PhoneAuthCredential credential = PhoneAuthProvider.credential(
//         verificationId: verificationId,
//         smsCode: otpController.text,
//       );
//
//       await FirebaseAuth.instance.signInWithCredential(credential);
//
//       final user = FirebaseAuth.instance.currentUser;
//
//       var doc = await FirebaseFirestore.instance
//           .collection("users")
//           .doc(user!.uid)
//           .get();
//
//       if (mounted) {
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(
//             builder: (context) =>
//             doc.exists ? const HomeScreen() : const UserInfoScreen(),
//           ),
//         );
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Invalid OTP")),
//       );
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("OTP Verification")),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//
//             Text("OTP sent to ${widget.phone}"),
//
//             const SizedBox(height: 20),
//
//             TextField(
//               controller: otpController,
//               keyboardType: TextInputType.number,
//               decoration: const InputDecoration(
//                 labelText: "Enter OTP",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//
//             const SizedBox(height: 20),
//
//             SizedBox(
//               width: double.infinity,
//               height: 50,
//               child: ElevatedButton(
//                 onPressed: verifyOTP,
//                 child: const Text("Verify"),
//               ),
//             ),
//
//           ],
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home.dart';

class OTPScreen extends StatefulWidget {
  final String phone;

  // Optional — only passed during registration, null during login
  final String? name;
  final String? email;

  const OTPScreen({
    super.key,
    required this.phone,
    this.name,   // nullable
    this.email,  // nullable
  });

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final TextEditingController otpController = TextEditingController();
  String verificationId = "";
  bool isSending = true;
  bool isVerifying = false;

  // True when called from RegisterScreen (name+email were passed in)
  bool get isRegistering => widget.name != null && widget.email != null;

  @override
  void initState() {
    super.initState();
    sendOTP();
  }

  void sendOTP() async {
    setState(() => isSending = true);

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: widget.phone,

      // Android auto-verification
      verificationCompleted: (PhoneAuthCredential credential) async {
        await FirebaseAuth.instance.signInWithCredential(credential);
        await handlePostVerification();
      },

      verificationFailed: (FirebaseAuthException e) {
        setState(() => isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Verification Failed")),
        );
      },

      codeSent: (String verId, int? resendToken) {
        setState(() {
          verificationId = verId;
          isSending = false;
        });
      },

      codeAutoRetrievalTimeout: (String verId) {
        verificationId = verId;
      },
    );
  }

  /// Called after successful OTP verification.
  /// - Registration: saves name+email to Firestore, goes to Home
  /// - Login: user doc already exists, goes straight to Home
  Future<void> handlePostVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection("users").doc(user.uid);
    final doc = await docRef.get();

    if (isRegistering) {
      if (!doc.exists) {
        await docRef.set({
          "uid": user.uid,
          "name": widget.name,
          "email": widget.email,
          "phone": widget.phone,
          "createdAt": FieldValue.serverTimestamp(),
        });
      }
    } else {
      // Login — block unregistered numbers
      if (!doc.exists) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("No account found. Please register first.")),
          );
          Navigator.popUntil(context, (route) => route.isFirst);
        }
        return;
      }
    }

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
      );
    }
  }

  void verifyOTP() async {
    if (otpController.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter the 6-digit OTP")),
      );
      return;
    }

    setState(() => isVerifying = true);

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpController.text.trim(),
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      await handlePostVerification();
    } catch (e) {
      setState(() => isVerifying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid OTP. Please try again.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isRegistering ? "Verify & Register" : "Login with OTP"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isSending) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text("Sending OTP..."),
            ] else ...[
              Text(
                "OTP sent to ${widget.phone}",
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 24),

              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: "Enter 6-digit OTP",
                  border: OutlineInputBorder(),
                  counterText: "",
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isVerifying ? null : verifyOTP,
                  child: isVerifying
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(isRegistering
                      ? "Verify & Register"
                      : "Verify & Login"),
                ),
              ),

              const SizedBox(height: 16),

              TextButton(
                onPressed: () {
                  setState(() => isSending = true);
                  sendOTP();
                },
                child: const Text("Resend OTP"),
              ),
            ],
          ],
        ),
      ),
    );
  }
}