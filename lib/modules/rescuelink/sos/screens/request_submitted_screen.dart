
import 'package:flutter/material.dart';

// ==========================================
// RESCUELINK LK - REQUEST CONFIRMATION
// ==========================================

class RequestSubmittedScreen extends StatelessWidget {
  final String helpType;
  final String location;
  final DateTime preparedAt;

  // Only pass these after real server acknowledgment.
  final String? serverRequestId;
  final DateTime? serverReceivedAt;

  const RequestSubmittedScreen({
    super.key,
    required this.helpType,
    required this.location,
    required this.preparedAt,
    this.serverRequestId,
    this.serverReceivedAt,
  });

  // COLORS
  static const Color navy = Color(0xFF071B4D);
  static const Color teal = Color(0xFF009F9F);
  static const Color darkTeal = Color(0xFF007B82);
  static const Color background = Color(0xFFF8FCFF);
  static const Color dividerColor = Color(0xFFE0E8F0);
  static const Color greyText = Color(0xFF4C596F);

  static const String logoPath =
      'assets/images/rescuelink/rescuelink_logo.png';

  bool get isServerReceived =>
      serverRequestId != null &&
      serverRequestId!.trim().isNotEmpty &&
      serverReceivedAt != null;

  // ==========================================
  // DATE AND TIME
  // ==========================================

  String _formatDate(BuildContext context, DateTime date) {
    final local = MaterialLocalizations.of(context);

    final formattedDate =
        local.formatMediumDate(date);

    final formattedTime = local.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );

    return '$formattedDate, $formattedTime';
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _header(BuildContext context) {
    return SizedBox(
      height: 65,
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: darkTeal,
                size: 26,
              ),
            ),
          ),

          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  logoPath,
                  height: 42,
                  width: 42,
                  fit: BoxFit.contain,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return const Icon(
                      Icons.health_and_safety_rounded,
                      color: teal,
                      size: 39,
                    );
                  },
                ),

                const SizedBox(width: 8),

                const Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'RescueLink ',
                        ),
                        TextSpan(
                          text: 'LK',
                          style: TextStyle(
                            color: Color(0xFF00BEB6),
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: navy,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 44),
        ],
      ),
    );
  }

  // ==========================================
  // GREEN TICK
  // ==========================================

  Widget _greenTick() {
    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(9),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFD2F1E9),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF008B79),
              Color(0xFF006B60),
            ],
          ),
        ),
        child: const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 68,
        ),
      ),
    );
  }

  // ==========================================
  // TITLE AND SUCCESS MESSAGE
  // ==========================================

  Widget _successMessage() {
    return Column(
      children: [
        const Text(
          'Request Submitted!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: navy,
            fontSize: 27,
            fontWeight: FontWeight.w900,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 10),

        Text(
          isServerReceived
              ? 'Your help request has reached the server.\n'
                  'This does not confirm rescue dispatch.'
              : 'Your help request form has been\n'
                  'completed successfully for this UI preview.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: greyText,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // DETAILS ROW
  // ==========================================

  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 14,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                child: Icon(
                  icon,
                  color: darkTeal,
                  size: 23,
                ),
              ),

              const SizedBox(width: 10),

              SizedBox(
                width: 84,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: greyText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              Container(
                width: 1,
                height: 30,
                color: dividerColor,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  value,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: navy,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (!isLast)
          const Divider(
            height: 1,
            thickness: 1,
            color: dividerColor,
          ),
      ],
    );
  }

  // ==========================================
  // SMALL DEMO STATUS
  // ==========================================

  Widget _demoLabel() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2DE),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFEFD5AC),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 13,
            color: Color(0xFF946000),
          ),
          SizedBox(width: 4),
          Text(
            'Demo · Not sent',
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFF805200),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WHITE REQUEST DETAILS CARD
  // ==========================================

  Widget _detailsCard(BuildContext context) {
    final displayDate = isServerReceived
        ? serverReceivedAt!
        : preparedAt;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: navy.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              _detailRow(
                icon: Icons.assignment_outlined,
                label: 'Request ID',
                value: isServerReceived
                    ? serverRequestId!
                    : 'Not issued',
              ),

              _detailRow(
                icon: Icons.medical_services_outlined,
                label: 'Help Type',
                value: helpType,
              ),

              _detailRow(
                icon: Icons.calendar_month_outlined,
                label: isServerReceived
                    ? 'Received At'
                    : 'Prepared At',
                value: _formatDate(
                  context,
                  displayDate,
                ),
              ),

              _detailRow(
                icon: Icons.location_on_outlined,
                label: 'Location',
                value: location.trim().isEmpty
                    ? 'Not provided'
                    : location.trim(),
                isLast: true,
              ),
            ],
          ),
        ),

        // Clearly identify an unsent UI-only request.
        if (!isServerReceived)
          Positioned(
            top: -12,
            right: 12,
            child: _demoLabel(),
          ),
      ],
    );
  }

  // ==========================================
  // VIEW MY REQUESTS BUTTON
  // ==========================================

  Widget _viewRequestsButton(BuildContext context) {
    return Container(
      height: 56,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF007A82),
            Color(0xFF00A1A1),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    _MyRequestsDemoScreen(
                  helpType: helpType,
                  location: location,
                  requestId: isServerReceived
                      ? serverRequestId
                      : null,
                  received: isServerReceived,
                ),
              ),
            );
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.description_outlined,
                  color: Colors.white,
                  size: 25,
                ),

                SizedBox(width: 11),

                Flexible(
                  child: Text(
                    'View My Requests',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),

                SizedBox(width: 13),

                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // BACK TO DASHBOARD BUTTON
  // ==========================================

  Widget _dashboardButton(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          Navigator.of(context).popUntil(
            (route) => route.isFirst,
          );
        },
        icon: const Icon(
          Icons.home_outlined,
          size: 25,
        ),
        label: const Text(
          'Back to Dashboard',
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: darkTeal,
          side: const BorderSide(
            color: teal,
            width: 1.4,
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final compact = screenHeight < 700;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 450,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Column(
                children: [
                  _header(context),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: compact ? 5 : 22,
                          ),

                          _greenTick(),

                          const SizedBox(height: 16),

                          _successMessage(),

                          const SizedBox(height: 34),

                          _detailsCard(context),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.only(
                      top: 10,
                      bottom: 18,
                    ),
                    child: Column(
                      children: [
                        _viewRequestsButton(context),

                        const SizedBox(height: 16),

                        _dashboardButton(context),
                      ],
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
}

// ==========================================
// MY REQUESTS - DEMO SCREEN
// ==========================================

class _MyRequestsDemoScreen extends StatelessWidget {
  final String helpType;
  final String location;
  final String? requestId;
  final bool received;

  const _MyRequestsDemoScreen({
    required this.helpType,
    required this.location,
    required this.requestId,
    required this.received,
  });

  @override
  Widget build(BuildContext context) {
    const Color navy = Color(0xFF071B4D);
    const Color teal = Color(0xFF009F9F);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FCFF),
      appBar: AppBar(
        title: const Text('My Requests'),
        foregroundColor: navy,
        backgroundColor: const Color(0xFFF8FCFF),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 450,
            ),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          received
                              ? 'Received by server'
                              : 'Demo — Not sent',
                          style: const TextStyle(
                            color: navy,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),

                        const Divider(height: 26),

                        Text(
                          'Request ID: ${requestId ?? "Not issued"}',
                        ),

                        const SizedBox(height: 12),

                        Text('Help Type: $helpType'),

                        const SizedBox(height: 12),

                        Text(
                          'Location: ${location.trim().isEmpty ? "Not provided" : location}',
                        ),

                        const SizedBox(height: 16),

                        Text(
                          received
                              ? 'Server receipt does not confirm rescue dispatch.'
                              : 'No SOS request has reached the server.',
                          style: const TextStyle(
                            color: Color(0xFF56647A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                  ),
                  label: const Text(
                    'Back to Confirmation',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: teal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(
                      double.infinity,
                      50,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
