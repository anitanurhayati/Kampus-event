import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../providers/app_state.dart';
import '../services/backend_service.dart';
import '../widgets/status_badge.dart';
import 'ticket_screen.dart';

/// Layar 8: Pembayaran QRIS (simulasi) dengan batas waktu 15 menit & tampilan merchant QRIS.
class PaymentQrisScreen extends StatefulWidget {
  final String registrationId;
  final EventModel event;

  const PaymentQrisScreen({
    super.key,
    required this.registrationId,
    required this.event,
  });

  @override
  State<PaymentQrisScreen> createState() => _PaymentQrisScreenState();
}

class _PaymentQrisScreenState extends State<PaymentQrisScreen> {
  Timer? _timer;
  Duration _remaining = RegistrationModel.paymentTimeout;
  bool _isConfirming = false;
  bool _expiredHandled = false;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _syncRemaining();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  RegistrationModel? _findRegistration(AppState state) {
    try {
      return state.userRegistrations.firstWhere(
        (r) => r.registrationId == widget.registrationId,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncRemaining() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    final reg = _findRegistration(state);
    if (reg == null) return;

    final rem = reg.remainingPaymentTime(DateTime.now());
    setState(() => _remaining = rem);

    if (rem == Duration.zero && !_expiredHandled) {
      _expiredHandled = true;
      _timer?.cancel();
      await state.refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Batas waktu pembayaran 15 menit habis. Pendaftaran dibatalkan.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _simulatePayNow() async {
    setState(() => _isConfirming = true);
    try {
      final paidReg = await context
          .read<AppState>()
          .confirmPayment(widget.registrationId);
      _timer?.cancel();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TicketScreen(
            registration: paidReg,
            event: widget.event,
          ),
        ),
      );
    } on BackendException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isConfirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reg = _findRegistration(context.watch<AppState>());
    final total = reg?.totalBayar ?? widget.event.harga;
    final qrisPayload =
        'QRIS:KAMPUSEVENT:${widget.registrationId}:${widget.event.eventId}:$total';

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          // Banner Countdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.accentLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: Color(0xFFB45309),
                ),
                const SizedBox(width: 8),
                Text(
                  'Selesaikan dalam ${AppFormatters.formatCountdown(_remaining)}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                const Text(
                  'Total pembayaran',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.formatRupiah(total),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                const StatusBadge(
                  label: 'Menunggu pembayaran',
                  tone: BadgeTone.warning,
                  showDot: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QRIS KampusEvent',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'NMID: ID10202600001234',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'QRIS',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          color: AppColors.primaryDark,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  child: QrImageView(
                    data: qrisPayload,
                    version: QrVersions.auto,
                    size: 190,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Bayar lewat e-wallet atau m-banking',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                const Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _WalletChip('GoPay'),
                    _WalletChip('OVO'),
                    _WalletChip('DANA'),
                    _WalletChip('ShopeePay'),
                    _WalletChip('m-Banking'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Setelah berhasil dibayar, tiket muncul otomatis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton.icon(
                onPressed: _isConfirming ? null : _simulatePayNow,
                icon: _isConfirming
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: const Text('Simulasi: Bayar Sekarang'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _isConfirming
                    ? null
                    : () async {
                        _timer?.cancel();
                        await context
                            .read<AppState>()
                            .cancelRegistration(widget.registrationId);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pendaftaran dibatalkan.'),
                          ),
                        );
                        Navigator.of(context).pop();
                      },
                child: const Text(
                  'Batalkan Pendaftaran',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletChip extends StatelessWidget {
  final String name;
  const _WalletChip(this.name);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.neutralLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        name,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
