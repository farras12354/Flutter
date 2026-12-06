import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'login.dart';

class SewaMobilPage extends StatefulWidget {
  final Map<String, dynamic> car;
  const SewaMobilPage({super.key, required this.car});

  @override
  State<SewaMobilPage> createState() => _SewaMobilPageState();
}

class _SewaMobilPageState extends State<SewaMobilPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _phoneController = TextEditingController();
  final _alamatController = TextEditingController();
  final _catatanController = TextEditingController();

  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;

  static const _defaultMobileBase = 'https://pmv9xlsz-3001.asse.devtunnels.ms';
  static const _defaultLocalBase = 'http://localhost:3001';

  String get _baseUrl {
    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return isMobile ? _defaultMobileBase : _defaultLocalBase;
  }

  int get _jumlahHari {
    if (_startDate == null || _endDate == null) return 0;
    return _endDate!.difference(_startDate!).inDays;
  }

  double get _totalHarga {
    final rawPrice = double.tryParse(widget.car['raw_price']?.toString() ?? '0') ?? 0;
    return rawPrice * _jumlahHari;
  }

  String _formatRupiah(double price) {
    final numVal = price.toInt();
    final str = numVal.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final formatted = str.replaceAllMapped(reg, (m) => '${m[1]}.');
    return 'Rp $formatted';
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final firstDate = isStart ? now : (_startDate ?? now).add(const Duration(days: 1));
    final initialDate = isStart
        ? (_startDate ?? now)
        : (_endDate ?? firstDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 2),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFFEF4444)),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(picked.add(const Duration(days: 1)))) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFEF4444),
          content: Text('Pilih tanggal mulai dan selesai sewa'),
        ),
      );
      return;
    }
    if (_jumlahHari < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFEF4444),
          content: Text('Tanggal selesai harus setelah tanggal mulai'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uri = Uri.parse('$_baseUrl/api/bookings');
      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'x-tunnel-skip-auth-redirect': '1',
          if (UserSession.token != null) 'Authorization': 'Bearer ${UserSession.token}',
        },
        body: jsonEncode({
          'car_id': widget.car['id'],
          'customer_name': _namaController.text.trim(),
          'customer_phone': _phoneController.text.trim(),
          'start_date': _startDate!.toIso8601String().substring(0, 10),
          'end_date': _endDate!.toIso8601String().substring(0, 10),
          'delivery_address': _alamatController.text.trim(),
          'total_price': _totalHarga,
          'notes': _catatanController.text.trim(),
        }),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (res.statusCode == 201) {
        _showSuccessDialog();
      } else {
        final data = jsonDecode(res.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFEF4444),
            content: Text(data['message'] ?? 'Gagal membuat booking'),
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

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              'Booking Berhasil!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Pesanan ${widget.car['name']} kamu sedang menunggu konfirmasi dari pihak rental.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _phoneController.dispose();
    _alamatController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageStr = widget.car['image']?.toString() ?? '';
    final isNetwork = imageStr.startsWith('http');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Form Pemesanan', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Mobil
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: isNetwork
                          ? Image.network(imageStr, width: 72, height: 72, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _carIcon())
                          : _carIcon(),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.car['name'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 4),
                          Text(widget.car['specs'] ?? '',
                              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                          const SizedBox(height: 6),
                          Text(
                            '${widget.car['price']} / hari',
                            style: const TextStyle(
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const Text('Data Penyewa', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              _buildField(controller: _namaController, label: 'Nama Lengkap',
                  hint: 'Masukkan nama lengkap', icon: Icons.person_rounded),
              const SizedBox(height: 14),
              _buildField(controller: _phoneController, label: 'Nomor Telepon',
                  hint: '08xxxxxxxxxx', icon: Icons.phone_rounded,
                  keyboardType: TextInputType.phone),

              const SizedBox(height: 20),
              const Text('Tanggal Sewa', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              // Tanggal Mulai & Selesai
              Row(
                children: [
                  Expanded(
                    child: _dateButton(
                      label: 'Mulai',
                      date: _startDate,
                      onTap: () => _pickDate(isStart: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _dateButton(
                      label: 'Selesai',
                      date: _endDate,
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ),
                ],
              ),

              // Durasi & Total
              if (_jumlahHari > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECDD3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_month_rounded, color: Color(0xFFEF4444), size: 18),
                          const SizedBox(width: 8),
                          Text('$_jumlahHari hari',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Text(
                        _formatRupiah(_totalHarga),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),
              const Text('Pengantaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              _buildField(
                controller: _alamatController,
                label: 'Alamat Pengantaran',
                hint: 'Jl. Contoh No. 1, Kota...',
                icon: Icons.location_on_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 14),
              _buildField(
                controller: _catatanController,
                label: 'Catatan (opsional)',
                hint: 'Instruksi tambahan untuk pihak rental...',
                icon: Icons.note_rounded,
                required: false,
                maxLines: 2,
              ),

              const SizedBox(height: 28),

              // Tombol Submit
              FilledButton.icon(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: _isLoading
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.car_rental_rounded, color: Colors.white),
                label: Text(
                  _isLoading ? 'Memproses...' : 'Ajukan Pemesanan',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateButton({required String label, required DateTime? date, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: date != null ? const Color(0xFFEF4444) : const Color(0xFFE2E8F0),
            width: date != null ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 16, color: Color(0xFFEF4444)),
                const SizedBox(width: 6),
                Text(
                  date != null
                      ? '${date.day}/${date.month}/${date.year}'
                      : 'Pilih tanggal',
                  style: TextStyle(
                    fontWeight: date != null ? FontWeight.bold : FontWeight.normal,
                    color: date != null ? Colors.black87 : const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ],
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
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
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
          ? (val) => (val == null || val.trim().isEmpty) ? '$label wajib diisi' : null
          : null,
    );
  }

  Widget _carIcon() {
    return Container(
      width: 72, height: 72,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.directions_car_rounded, color: Color(0xFFEF4444), size: 36),
    );
  }
}
