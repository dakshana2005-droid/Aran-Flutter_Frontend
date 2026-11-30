import 'package:flutter/material.dart';

import '../../../../l10n/nearfix_localizations.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';

class DemoFinishWorkButton extends StatelessWidget {
  const DemoFinishWorkButton({super.key, required this.booking});

  final BookingModel booking;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const ValueKey('simulate_provider_work_finished'),
      onPressed: () {
        if (BookingRepository.simulateProviderFinishingWork(booking.id)) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: NearFixCustomerText(
              'Could not mark the demo work finished. Check the booking and try again.',
            ),
          ),
        );
      },
      child: const NearFixCustomerText(
        'Simulate Provider Finishing Work (Demo)',
        textAlign: TextAlign.center,
      ),
    );
  }
}
