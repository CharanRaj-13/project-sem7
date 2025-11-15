import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final ageController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isValidPassword(String password) {
    final regex = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&]).{8,}$',
    );
    return regex.hasMatch(password);
  }

  Future<void> registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'name': nameController.text.trim(),
            'age': ageController.text.trim(),
            'email': emailController.text.trim(),
            'password': passwordController.text.trim(),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Signup successful! Please login.")),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Signup failed: ${e.toString()}")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;
    final width = media.width;
    final height = media.height;

    final titleFont = width * 0.08;
    final spacing = height * 0.02;
    final fieldHeight = height * 0.07;
    final buttonHeight = height * 0.07;
    final horizontalPadding = width * 0.06;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Text(
                    "Sign Up",
                    style: TextStyle(
                      fontSize: titleFont,
                      color: Colors.lightBlueAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: spacing * 1.5),
                  buildTextField("Name", nameController, height: fieldHeight),
                  SizedBox(height: spacing),
                  buildTextField(
                    "Age",
                    ageController,
                    isNumber: true,
                    height: fieldHeight,
                  ),
                  SizedBox(height: spacing),
                  buildTextField(
                    "Email",
                    emailController,
                    isEmail: true,
                    height: fieldHeight,
                  ),
                  SizedBox(height: spacing),
                  buildTextField(
                    "Password",
                    passwordController,
                    isPassword: true,
                    height: fieldHeight,
                    validator: (value) {
                      if (!isValidPassword(value!)) {
                        return "Min 8 chars with upper, lower, number, symbol";
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: spacing),
                  buildTextField(
                    "Confirm Password",
                    confirmPasswordController,
                    isPassword: true,
                    height: fieldHeight,
                    validator: (value) {
                      if (value != passwordController.text) {
                        return "Passwords do not match";
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: spacing * 2),
                  SizedBox(
                    width: double.infinity,
                    height: buttonHeight,
                    child: ElevatedButton(
                      onPressed: registerUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.lightBlueAccent,
                        foregroundColor: Colors.black,
                        textStyle: TextStyle(fontSize: width * 0.045),
                      ),
                      child: const Text("Register"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildTextField(
    String label,
    TextEditingController controller, {
    bool isPassword = false,
    bool isEmail = false,
    bool isNumber = false,
    String? Function(String?)? validator,
    double? height,
  }) {
    return SizedBox(
      height: height,
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: isNumber
            ? TextInputType.number
            : (isEmail ? TextInputType.emailAddress : TextInputType.text),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.lightBlueAccent),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.lightBlueAccent),
          ),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.blue),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        validator:
            validator ??
            (value) {
              if (value == null || value.isEmpty) return "$label is required";
              return null;
            },
      ),
    );
  }
}
