import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../../../core/app_colors.dart';
import '../providers/dashboard_provider.dart';

class PatientRegistrationScreen extends StatefulWidget {
  const PatientRegistrationScreen({super.key});

  @override
  State<PatientRegistrationScreen> createState() => _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState extends State<PatientRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _parentController = TextEditingController();
  final _contactController = TextEditingController();
  final _notesController = TextEditingController();
  String _gender = 'Male';

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final success = await context.read<DashboardProvider>().registerPatient({
        'name': _nameController.text.trim(),
        'gender': _gender,
        'age_weeks': int.tryParse(_ageController.text) ?? 0,
        'weight': double.tryParse(_weightController.text) ?? 0.0,
        'parent_name': _parentController.text.trim(),
        'contact_number': _contactController.text.trim(),
        'medical_notes': _notesController.text.trim(),
      });

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Patient Registered Successfully!')),
        );
        Navigator.pop(context);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration Failed. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('NEW PATIENT REGISTER', style: GoogleFonts.inter(fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 14)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeInDown(
                child: Text(
                  'Onboard Baby',
                  style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                delay: const Duration(milliseconds: 200),
                child: Text(
                  'Enter patient details to start AI tracking.',
                  style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 40),
              
              _buildField('Full Name *', _nameController, Icons.person_outline),
              const SizedBox(height: 20),
              _buildGenderDropdown(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _buildField('Age (weeks) *', _ageController, Icons.cake_outlined, keyboardType: TextInputType.number)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildField('Weight (kg) *', _weightController, Icons.monitor_weight_outlined, keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 20),
              _buildField('Parent / Guardian Name *', _parentController, Icons.family_restroom_outlined),
              const SizedBox(height: 20),
              _buildField('Contact Number', _contactController, Icons.phone_outlined, keyboardType: TextInputType.phone),
              const SizedBox(height: 20),
              _buildField('Clinical Notes', _notesController, Icons.note_add_outlined, maxLines: 3),
              
              const SizedBox(height: 60),
              
              FadeInUp(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: context.watch<DashboardProvider>().isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      backgroundColor: AppColors.cyan,
                    ),
                    child: context.watch<DashboardProvider>().isLoading
                        ? const CircularProgressIndicator(color: AppColors.background)
                        : Text('COMPLETE REGISTRATION', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: AppColors.background)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return FadeInLeft(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('GENDER', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 1)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceGlass,
              borderRadius: BorderRadius.circular(16),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _gender,
                isExpanded: true,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Colors.black, fontSize: 16),
                items: ['Male', 'Female'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _gender = val!),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, IconData icon, {int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
    return FadeInLeft(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(label.toUpperCase(), style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.cyan, letterSpacing: 1)),
          ),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            style: const TextStyle(color: Colors.black, fontSize: 16),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.surfaceGlass,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.cyan, width: 1)),
            ),
            validator: (value) => (label.contains('*') && (value == null || value.isEmpty)) ? 'This field is required' : null,
          ),
        ],
      ),
    );
  }
}
