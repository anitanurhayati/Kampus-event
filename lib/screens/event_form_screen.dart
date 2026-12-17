import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../services/backend_service.dart';
import '../widgets/event_poster.dart';

/// Layar 13: Form Buat / Edit Acara (Gambar 3.20).
class EventFormScreen extends StatefulWidget {
  final EventModel? existingEvent;

  const EventFormScreen({super.key, this.existingEvent});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _lokasiCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _kuotaCtrl = TextEditingController();
  final _deskripsiCtrl = TextEditingController();

  String _kategori = EventCategories.all.first;
  DateTime _tanggalMulai = DateTime.now().add(const Duration(days: 7));
  DateTime _tanggalSelesai = DateTime.now().add(const Duration(days: 7));
  DateTime _batasDaftar = DateTime.now().add(const Duration(days: 5));
  String _jamMulai = '09.00';
  String _jamSelesai = '12.00';
  int _gradientIndex = 0;

  Uint8List? _pickedPosterBytes;
  String? _pickedPosterName;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existingEvent;
    if (e != null) {
      _namaCtrl.text = e.nama;
      _lokasiCtrl.text = e.lokasi;
      _hargaCtrl.text = e.harga.toString();
      _kuotaCtrl.text = e.kuota.toString();
      _deskripsiCtrl.text = e.deskripsi;
      _kategori = EventCategories.all.contains(e.kategori)
          ? e.kategori
          : EventCategories.all.first;
      _tanggalMulai = e.tanggalMulai;
      _tanggalSelesai = e.tanggalSelesai;
      _batasDaftar = e.batasDaftar;
      _jamMulai = e.jamMulai;
      _jamSelesai = e.jamSelesai;
      _gradientIndex = e.posterGradientIndex;
    } else {
      _hargaCtrl.text = '0';
      _kuotaCtrl.text = '40';
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _lokasiCtrl.dispose();
    _hargaCtrl.dispose();
    _kuotaCtrl.dispose();
    _deskripsiCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => onPicked(picked));
    }
  }

  Future<void> _pickTime({
    required String initial,
    required ValueChanged<String> onPicked,
  }) async {
    final parts = initial.split('.');
    final initTime = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initTime);
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() => onPicked('$hh.$mm'));
    }
  }

  Future<void> _pickPoster() async {
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 80,
      );
      if (xfile == null) return;
      final bytes = await xfile.readAsBytes();
      setState(() {
        _pickedPosterBytes = bytes;
        _pickedPosterName = xfile.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memilih gambar poster. Menggunakan warna tema.'),
        ),
      );
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dateOnly(_batasDaftar).isAfter(_dateOnly(_tanggalMulai))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Batas pendaftaran tidak boleh setelah tanggal mulai.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    if (_dateOnly(_tanggalSelesai).isBefore(_dateOnly(_tanggalMulai))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal selesai tidak boleh sebelum tanggal mulai.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final kuotaVal = int.parse(_kuotaCtrl.text.trim());
    if (widget.existingEvent != null &&
        kuotaVal < widget.existingEvent!.terdaftar) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kuota minimal ${widget.existingEvent!.terdaftar} (sesuai jumlah peserta terdaftar).',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final state = context.read<AppState>();
    final organizer = state.currentOrganizer;
    if (organizer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aktifkan profil Organizer dulu.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final harga = int.parse(_hargaCtrl.text.trim());
      final kuota = int.parse(_kuotaCtrl.text.trim());

      if (widget.existingEvent == null) {
        final newEvent = EventModel(
          eventId: '',
          organizerId: organizer.organizerId,
          organizerName: organizer.namaOrganisasi,
          nama: _namaCtrl.text.trim(),
          kategori: _kategori,
          posterGradientIndex: _gradientIndex,
          deskripsi: _deskripsiCtrl.text.trim(),
          tanggalMulai: _tanggalMulai,
          jamMulai: _jamMulai,
          tanggalSelesai: _tanggalSelesai,
          jamSelesai: _jamSelesai,
          lokasi: _lokasiCtrl.text.trim(),
          batasDaftar: DateTime(
            _batasDaftar.year,
            _batasDaftar.month,
            _batasDaftar.day,
            23,
            59,
          ),
          kuota: kuota,
          harga: harga,
          status: EventStatus.menunggu,
        );
        await state.createEvent(
          event: newEvent,
          posterBytes: _pickedPosterBytes,
          posterFileName: _pickedPosterName,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Acara berhasil diajukan dan menunggu persetujuan Admin.',
            ),
          ),
        );
      } else {
        final updated = widget.existingEvent!.copyWith(
          nama: _namaCtrl.text.trim(),
          kategori: _kategori,
          posterGradientIndex: _gradientIndex,
          deskripsi: _deskripsiCtrl.text.trim(),
          tanggalMulai: _tanggalMulai,
          jamMulai: _jamMulai,
          tanggalSelesai: _tanggalSelesai,
          jamSelesai: _jamSelesai,
          lokasi: _lokasiCtrl.text.trim(),
          batasDaftar: DateTime(
            _batasDaftar.year,
            _batasDaftar.month,
            _batasDaftar.day,
            23,
            59,
          ),
          kuota: kuota,
          harga: harga,
        );
        await state.updateEvent(
          event: updated,
          posterBytes: _pickedPosterBytes,
          posterFileName: _pickedPosterName,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perubahan acara berhasil disimpan.')),
        );
      }
      Navigator.of(context).pop(true);
    } on BackendException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingEvent != null;
    final previewUrl = _pickedPosterBytes != null
        ? 'data:image/png;base64,${base64Encode(_pickedPosterBytes!)}'
        : (widget.existingEvent?.posterUrl ?? '');

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Acara' : 'Buat Acara')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            const Text(
              'Nama acara',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _namaCtrl,
              decoration: const InputDecoration(hintText: 'Workshop Flutter Pemula'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama acara wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            const Text(
              'Kategori',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _kategori,
              items: EventCategories.all
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _kategori = v);
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _PickerField(
                    label: 'Tanggal mulai',
                    value: AppFormatters.formatDateShort(_tanggalMulai),
                    onTap: () => _pickDate(
                      initial: _tanggalMulai,
                      onPicked: (d) {
                        _tanggalMulai = d;
                        if (_tanggalSelesai.isBefore(d)) {
                          _tanggalSelesai = d;
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PickerField(
                    label: 'Jam mulai',
                    value: _jamMulai,
                    onTap: () => _pickTime(
                      initial: _jamMulai,
                      onPicked: (t) => _jamMulai = t,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _PickerField(
                    label: 'Tanggal selesai',
                    value: AppFormatters.formatDateShort(_tanggalSelesai),
                    onTap: () => _pickDate(
                      initial: _tanggalSelesai,
                      onPicked: (d) => _tanggalSelesai = d,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PickerField(
                    label: 'Jam selesai',
                    value: _jamSelesai,
                    onTap: () => _pickTime(
                      initial: _jamSelesai,
                      onPicked: (t) => _jamSelesai = t,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Lokasi',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _lokasiCtrl,
              decoration:
                  const InputDecoration(hintText: 'Lab Komputer 2, Gedung B'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Lokasi wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Harga (0 = gratis)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _hargaCtrl,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final val = int.tryParse(v ?? '');
                          if (val == null || val < 0) return 'Angka >= 0';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kuota',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _kuotaCtrl,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final val = int.tryParse(v ?? '');
                          if (val == null || val <= 0) return 'Min 1';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _PickerField(
              label: 'Batas pendaftaran',
              value: AppFormatters.formatDateShort(_batasDaftar),
              onTap: () => _pickDate(
                initial: _batasDaftar,
                onPicked: (d) => _batasDaftar = d,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Deskripsi',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _deskripsiCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Jelaskan detail acara dan ketentuan peserta...',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            const Text(
              'Poster',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickPoster,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.border,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  children: [
                    EventPoster(
                      posterUrl: previewUrl,
                      label: _namaCtrl.text.isEmpty ? _kategori : _namaCtrl.text,
                      gradientIndex: _gradientIndex,
                      width: double.infinity,
                      height: 110,
                      borderRadius: 10,
                      fontSize: 13,
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Unggah poster dari galeri',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Warna tema: ',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                ...List.generate(
                  EventPoster.gradients.length,
                  (idx) => GestureDetector(
                    onTap: () => setState(() => _gradientIndex = idx),
                    child: Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: EventPoster.gradients[idx],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _gradientIndex == idx
                              ? AppColors.textPrimary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(isEdit ? 'Simpan Perubahan' : 'Ajukan Acara'),
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PickerField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(),
            child: Text(value, style: const TextStyle(fontSize: 14)),
          ),
        ),
      ],
    );
  }
}
