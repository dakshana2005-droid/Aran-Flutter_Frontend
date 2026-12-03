import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'donation_needs_screen.dart';
import 'pickup_request_status_screen.dart';

Future<pw.MemoryImage?> _loadAssetImage(String assetPath) async {
  if (assetPath.trim().isEmpty) return null;
  try {
    final data = await rootBundle.load(assetPath);
    return pw.MemoryImage(data.buffer.asUint8List());
  } catch (_) {
    return null;
  }
}

/// Generates a formatted A4 PDF summary for [pledge] without exposing sensitive
/// contact details or misrepresenting offline demo drafts as verified receipts.
Future<Uint8List> buildDonationSummaryPdfBytes({
  required DonationPledge pledge,
  required String selectedDistrict,
  PickupWorkflowState? pickupState,
}) async {
  final logoImage = await _loadAssetImage(
    'assets/images/rescuelink/rescuelink_logo.png',
  );

  final itemImages = <String, pw.MemoryImage?>{};
  for (final item in pledge.items) {
    if (!itemImages.containsKey(item.asset)) {
      itemImages[item.asset] = await _loadAssetImage(item.asset);
    }
  }

  final pdf = pw.Document();

  const navy = PdfColor.fromInt(0xFF081344);
  const teal = PdfColor.fromInt(0xFF007C80);
  const lightAqua = PdfColor.fromInt(0xFFECF7FD);
  const borderMint = PdfColor.fromInt(0xFFBCEBE5);
  const muted = PdfColor.fromInt(0xFF4A5568);
  const amberBg = PdfColor.fromInt(0xFFFEF3C7);
  const amberBorder = PdfColor.fromInt(0xFFF59E0B);
  const amberText = PdfColor.fromInt(0xFF92400E);

  final cleanDistrict = selectedDistrict.trim().isNotEmpty
      ? selectedDistrict.trim()
      : (pledge.area.trim().isNotEmpty ? pledge.area.trim() : 'Mannar');

  final reliefCentreDisplay =
      cleanDistrict != pledge.area.trim() && pledge.area.trim().isNotEmpty
          ? '$cleanDistrict Relief Centre (Pending coordination)'
          : pledge.reliefCentre;

  final handoverMethod =
      pledge.fulfillmentType == DonationFulfillmentType.dropOff
          ? 'Drop-off at Centre'
          : 'Volunteer Pick-up';

  final readinessDisplay = pledge.supplyReadiness.trim().isNotEmpty
      ? pledge.supplyReadiness.trim()
      : pledge.scheduledSlot;

  final submissionDisplay = pledge.isSubmittedToBackend
      ? pledge.submissionStatus
      : 'Not Submitted (Offline Demo)';
  final isPickup = pledge.fulfillmentType == DonationFulfillmentType.pickup;
  final statusLower = pledge.submissionStatus.toLowerCase();
  final isDelivered =
      statusLower.contains('deliver') && !statusLower.contains('not deliver');
  final deliveryDisplay = isPickup && pickupState != null
      ? pickupState.deliveryStatusLabel
      : (isDelivered
            ? 'Delivered'
            : (pledge.isSubmittedToBackend
                  ? 'Not Delivered'
                  : 'Not Delivered (Offline Demo)'));

  final collectionPhotoImage =
      (pickupState != null &&
          pickupState.collectionPhotoConsent &&
          pickupState.collectionPhotoBytes != null)
      ? pw.MemoryImage(pickupState.collectionPhotoBytes!)
      : null;

  final collectedAtDisplay = pickupState?.collectedAt != null
      ? DateFormat('MMM dd, yyyy - hh:mm a').format(pickupState!.collectedAt!)
      : null;

  final donorIdentityDisplay = pledge.isAnonymous
      ? 'Anonymous Donor (Identity Protected)'
      : pledge.donorName;

  final savedAtDisplay = DateFormat(
    'MMM dd, yyyy - hh:mm a',
  ).format(pledge.createdAt);

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      header: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 38, height: 38),
                    pw.SizedBox(width: 10),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.RichText(
                        text: pw.TextSpan(
                          children: [
                            pw.TextSpan(
                              text: 'RescueLink ',
                              style: pw.TextStyle(
                                color: navy,
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.TextSpan(
                              text: 'LK',
                              style: pw.TextStyle(
                                color: teal,
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      pw.Text(
                        'Relief | Donate | Support',
                        style: const pw.TextStyle(
                          color: navy,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Donation Summary',
                    style: pw.TextStyle(
                      color: navy,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Ref: ${pledge.referenceId}',
                    style: pw.TextStyle(
                      color: teal,
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: borderMint, thickness: 1.2),
          pw.SizedBox(height: 10),
        ],
      ),
      footer: (context) => pw.Column(
        children: [
          pw.Divider(color: borderMint, thickness: 0.8),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'RescueLink LK - Offline Demo Summary (Not Submitted / Not Verified)',
                style: const pw.TextStyle(color: muted, fontSize: 8.5),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(color: muted, fontSize: 8.5),
              ),
            ],
          ),
        ],
      ),
      build: (context) => [
        // Offline demo disclosure banner
        if (!pledge.isSubmittedToBackend)
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: amberBg,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: amberBorder, width: 0.8),
            ),
            child: pw.Text(
              'OFFLINE DEMO DRAFT - NOT SUBMITTED & NOT DELIVERED: '
              'This document is a local summary of your staged pledge and is not an official verified receipt.',
              style: pw.TextStyle(
                color: amberText,
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        if (!pledge.isSubmittedToBackend) pw.SizedBox(height: 14),

        // Key pledge metadata card
        pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            color: lightAqua,
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: borderMint, width: 1),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Pledge & Coordination Details',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              _detailRow('Reference Number', pledge.referenceId, navy, muted),
              _detailRow('Saved Date & Time', savedAtDisplay, navy, muted),
              _detailRow('Selected District', cleanDistrict, navy, muted),
              _detailRow('Relief Centre', reliefCentreDisplay, navy, muted),
              _detailRow(
                'Donor Identity',
                donorIdentityDisplay,
                navy,
                muted,
              ),
              _detailRow('Submission Status', submissionDisplay, amberText, muted),
              _detailRow('Delivery Status', deliveryDisplay, amberText, muted),
              _detailRow('Handover Method', handoverMethod, navy, muted),
              _detailRow('Supply Readiness', readinessDisplay, navy, muted),
              if (isPickup && (pledge.pickupAddress ?? '').trim().isNotEmpty)
                _detailRow(
                  'Pickup Address',
                  pledge.pickupAddress!.trim(),
                  navy,
                  muted,
                ),
              if (isPickup && pickupState != null) ...[
                _detailRow(
                  'Assigned Volunteer',
                  pickupState.volunteer.name,
                  navy,
                  muted,
                ),
                _detailRow(
                  'Verification Status',
                  pickupState.stage == PickupStage.collected
                      ? 'Verified'
                      : 'Pending Verification',
                  teal,
                  muted,
                ),
                _detailRow(
                  'Collection Status',
                  pickupState.collectionStatusLabel,
                  navy,
                  muted,
                ),
                if (collectedAtDisplay != null)
                  _detailRow(
                    'Collection Date & Time',
                    collectedAtDisplay,
                    navy,
                    muted,
                  ),
              ],
            ],
          ),
        ),
        if (collectionPhotoImage != null) ...[
          pw.SizedBox(height: 16),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: borderMint, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Collection Photo (Consented)',
                  style: pw.TextStyle(
                    color: navy,
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.ClipRRect(
                    horizontalRadius: 8,
                    verticalRadius: 8,
                    child: pw.Image(
                      collectionPhotoImage,
                      height: 160,
                      fit: pw.BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        pw.SizedBox(height: 16),

        // Donated items heading
        pw.Text(
          'Donated Items (${pledge.items.length})',
          style: pw.TextStyle(
            color: navy,
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),

        // Items list (multi-page friendly)
        for (int i = 0; i < pledge.items.length; i++) ...[
          _buildItemRow(
            index: i + 1,
            item: pledge.items[i],
            image: itemImages[pledge.items[i].asset],
            navy: navy,
            teal: teal,
            muted: muted,
            borderMint: borderMint,
          ),
          pw.SizedBox(height: 8),
        ],

        if (pledge.specialNotes.trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderMint, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Special Instructions / Handling Notes',
                  style: pw.TextStyle(
                    color: navy,
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  pledge.specialNotes.trim(),
                  style: const pw.TextStyle(color: muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],

        pw.SizedBox(height: 18),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: lightAqua,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Text(
            'Thank you for supporting communities in need through RescueLink LK. '
            'Your generosity brings hope and essential relief to families across Sri Lanka.',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              color: teal,
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );

  return pdf.save();
}

pw.Widget _detailRow(
  String label,
  String value,
  PdfColor valueColor,
  PdfColor labelColor,
) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 135,
          child: pw.Text(
            '$label:',
            style: pw.TextStyle(
              color: labelColor,
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(
              color: valueColor,
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _buildItemRow({
  required int index,
  required DonationItemPledge item,
  required pw.MemoryImage? image,
  required PdfColor navy,
  required PdfColor teal,
  required PdfColor muted,
  required PdfColor borderMint,
}) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color: PdfColors.white,
      borderRadius: pw.BorderRadius.circular(8),
      border: pw.Border.all(color: borderMint, width: 1),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (image != null) ...[
          pw.ClipRRect(
            horizontalRadius: 6,
            verticalRadius: 6,
            child: pw.Image(
              image,
              width: 40,
              height: 40,
              fit: pw.BoxFit.cover,
            ),
          ),
          pw.SizedBox(width: 10),
        ],
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                '$index. ${item.title}',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Condition: ${item.condition}',
                style: pw.TextStyle(color: muted, fontSize: 9.5),
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 10),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: pw.BoxDecoration(
            color: const PdfColor.fromInt(0xFFE0F7F6),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Text(
            '${item.quantity} ${item.unit}',
            style: pw.TextStyle(
              color: teal,
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}
