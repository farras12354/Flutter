import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class TambahMobilPage extends StatefulWidget {
  const TambahMobilPage({super.key});

  @override
  State<TambahMobilPage> createState() => _TambahMobilPageState();
}

class _TambahMobilPageState extends State<TambahMobilPage> {
  final _formKey = GlobalKey<FormState>();

  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _platController = TextEditingController();
  final _tahunController = TextEditingController();
  final _warnaController = TextEditingController();
  final _hargaController = TextEditingController();

  String _status = 'available';
  XFile? _pickedImage;
  bool _isLoading = false;

  static const _defaultMobileBase = 'https://pmv9xlsz-3001.asse.devtunnels.ms';
  static const _defaultLocalBase = 'http://localhost:3001';

  String get _baseUrl {
    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return isMobile ? _defaultMobileBase : _defaultLocalBase;
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _platController.dispose();
    _tahunController.dispose();
    _warnaController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1200,
    );
    if (image != null) {
      setState(() => _pickedImage = image);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final uri = Uri.parse('$_baseUrl/api/cars');
      final request = http.MultipartRequest('POST', uri);

      request.headers['x-tunnel-skip-auth-redirect'] = '1';

      request.fields['brand'] = _brandController.text.trim();
      request.fields['model'] = _modelController.text.trim();
      request.fields['license_plate'] = _platController.text.trim();
      request.fields['year'] = _tahunController.text.trim();
      request.fields['color'] = _warnaController.text.trim();
      request.fields['price_per_day'] = _hargaController.text.trim();
      request.fields['status'] = _status;

      if (_pickedImage != null) {
        final bytes = await _pickedImage!.readAsBytes();
        final fileName = _pickedImage!.name;
        final ext = fileName.split('.').last.toLowerCase();
        final mimeType = ext == 'png'
            ? 'image/png'
            : ext == 'webp'
                ? 'image/webp'
                : 'image/jpeg';
        request.files.add(http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: fileName,
          contentType: MediaType.parse(mimeType),
        ));
      }

      final response = await request.send().timeout(const Duration(seconds: 30));
      final body = await response.stream.bytesToString();

      if (!mounted) return;

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('Mobil berhasil ditambahkan!'),
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEF4444),
            content: Text('Gagal: $body'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          content: Text('Error: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Tambah Mobil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Upload Gambar
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _pickedImage != null
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFE2E8F0),
                      width: _pickedImage != null ? 2 : 1,
                    ),
                  ),
                  child: _pickedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.file(
                            File(_pickedImage!.path),
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F2),
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: const Icon(
                                Icons.add_photo_alternate_rounded,
                                size: 36,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Tap untuk pilih gambar',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'JPG, PNG, WEBP — maks. 5MB',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              if (_pickedImage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Ganti Gambar'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Form Fields
              _buildField(
                controller: _brandController,
                label: 'Merek Mobil',
                hint: 'Toyota, Honda, Daihatsu...',
                icon: Icons.branding_watermark_rounded,
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _modelController,
                label: 'Model',
                hint: 'Avanza, Brio, Xenia...',
                icon: Icons.directions_car_rounded,
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _platController,
                label: 'Plat Nomor',
                hint: 'B 1234 XYZ',
                icon: Icons.confirmation_number_rounded,
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _tahunController,
                label: 'Tahun',
                hint: '2022',
                icon: Icons.calendar_today_rounded,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _warnaController,
                label: 'Warna',
                hint: 'Hitam, Putih, Silver...',
                icon: Icons.palette_rounded,
                required: false,
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _hargaController,
                label: 'Harga per Hari (Rp)',
                hint: '350000',
                icon: Icons.payments_rounded,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 14),

              // Status
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    prefixIcon: Icon(Icons.info_outline_rounded),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'available', child: Text('Tersedia')),
                    DropdownMenuItem(
                        value: 'rented', child: Text('Sedang Disewa')),
                    DropdownMenuItem(
                        value: 'maintenance', child: Text('Perawatan')),
                  ],
                  onChanged: (val) => setState(() => _status = val!),
                ),
              ),

              const SizedBox(height: 28),

              // Tombol Submit
              FilledButton.icon(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_circle_rounded),
                label: Text(
                  _isLoading ? 'Mengunggah...' : 'Tambah Mobil',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      validator: required
          ? (val) {
              if (val == null || val.trim().isEmpty) {
                return '$label wajib diisi';
              }
              return null;
            }
          : null,
    );
  }
}
