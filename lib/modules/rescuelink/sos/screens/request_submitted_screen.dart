import 'request_submitted_screen.dart';
import 'package:flutter/material.dart';

// =============================================
// RESCUELINK LK - CONFIRMATION SCREEN
// UI DEMO ONLY - NOT SENT TO SERVER
// =============================================

class RequestSubmittedScreen extends StatelessWidget {
  final String helpType;
  final String location;
  final DateTime preparedAt;

  const RequestSubmittedScreen({
    super.key,
    required this.helpType,
    required this.location,
    required this.preparedAt,
  });

  static const Color navy = Color(0xFF071D4D);
  static const Color teal = Color(0xFF009F9F);
  static const Color darkTeal = Color(0xFF007F87);
  static const Color background = Color(0xFFF8FCFF);
  static const Color border = Color(0xFFDDE8EF);

  static const String logo =
      'assets/images/rescuelink/rescuelink_logo.png';

  // =============================================
  // DATE AND TIME
  // =============================================

  String _formattedDate(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);

    final date = localizations.formatMediumDate(preparedAt);

    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(preparedAt),
    );

    return '$date, $time';
  }

  // =============================================
  // BACK TO DASHBOARD
  // =============================================

  void _backToDashboard(BuildContext context) {
    Navigator.of(context).popUntil(
      (route) => route.isFirst,
    );
  }

  // =============================================
  // HEADER
  // =============================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 65,
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: darkTeal,
                size: 27,
              ),
            ),
          ),

          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  logo,
                  height: 43,
                  width: 43,
                  fit: BoxFit.contain,
                  errorBuilder:
                      (context, error, stackTrace) {
                    return const Icon(
                      Icons.health_and_safety_rounded,
                      color: teal,
                      size: 38,
                    );
                  },
                ),

                const SizedBox(width: 8),

                const Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'RescueLink '),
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
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: navy,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 48),
        ],
      ),
    );
  }

  // =============================================
  // LARGE CHECK ICON
  // =============================================

  Widget _buildSuccessIcon() {
    return Container(
      width: 118,
      height: 118,
      padding: const EdgeInsets.all(9),
      decoration: const BoxDecoration(
        color: Color(0xFFD5F2EB),
        shape: BoxShape.circle,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF008A75),
              Color(0xFF006F61),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 66,
        ),
      ),
    );
  }

  // =============================================
  // REQUEST INFORMATION ROW
  // =============================================

  Widget _infoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 25,
            color: darkTeal,
          ),

          const SizedBox(width: 13),

          SizedBox(
            width: 100,
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFF47566A),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Container(
            width: 1,
            height: 32,
            color: border,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Text(
              value,
              softWrap: true,
              style: const TextStyle(
                color: navy,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================
  // REQUEST DETAILS CARD
  // =============================================

  Widget _buildDetailsCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          _infoRow(
            icon: Icons.assignment_outlined,
            title: 'Request ID',
            value: 'Not issued',
          ),

          const Divider(
            height: 1,
            color: border,
          ),

          _infoRow(
            icon: Icons.medical_services_outlined,
            title: 'Help Type',
            value: helpType,
          ),

          const Divider(
            height: 1,
            color: border,
          ),

          _infoRow(
            icon: Icons.calendar_month_outlined,
            title: 'Prepared At',
            value: _formattedDate(context),
          ),

          const Divider(
            height: 1,
            color: border,
          ),

          _infoRow(
            icon: Icons.location_on_outlined,
            title: 'Location',
            value: location.trim().isEmpty
                ? 'Not provided'
                : location,
          ),
        ],
      ),
    );
  }

  // =============================================
  // NOT SENT - DEMO STATUS
  // =============================================

  Widget _buildDemoStatus() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E5),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFFF0D5A8),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF946000),
            size: 23,
          ),

          SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo — Not sent',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF795000),
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'This is a UI preview only. '
                  'No SOS request has reached a server '
                  'and no rescue has been dispatched.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF795000),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================
  // VIEW MY REQUESTS BUTTON
  // =============================================

  Widget _viewRequestsButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 57,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                darkTeal,
                teal,
              ],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) =>
                      _DemoMyRequestsScreen(
                    helpType: helpType,
                    location: location,
                    preparedAt: preparedAt,
                  ),
                ),
              );
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.description_outlined,
                    color: Colors.white,
                    size: 24,
                  ),

                  SizedBox(width: 10),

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

                  SizedBox(width: 10),

                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =============================================
  // BACK TO DASHBOARD BUTTON
  // =============================================

  Widget _dashboardButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton.icon(
        onPressed: () => _backToDashboard(context),
        style: OutlinedButton.styleFrom(
          foregroundColor: darkTeal,
          backgroundColor: Colors.white,
          side: const BorderSide(
            color: teal,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(
          Icons.home_outlined,
          size: 25,
        ),
        label: const Text(
          'Back to Dashboard',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  // =============================================
  // MAIN UI
  // =============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 480,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Column(
                children: [
                  _buildHeader(context),

                  // Scrollable content for small devices
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        vertical: 20,
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 18),

                          // Tick represents local draft preparation.
                          _buildSuccessIcon(),

                          const SizedBox(height: 19),

                          const Text(
                            'Request Preview Created!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: navy,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                            ),
                          ),

                          const SizedBox(height: 10),

                          const Text(
                            'Your help request form is ready '
                            'for review in this UI demo.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF4D5B70),
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),

                          const SizedBox(height: 22),

                          _buildDemoStatus(),

                          const SizedBox(height: 22),

                          _buildDetailsCard(context),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Fixed action buttons
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 10,
                      bottom: 17,
                    ),
                    child: Column(
                      children: [
                        _viewRequestsButton(context),

                        const SizedBox(height: 14),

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

// =============================================
// MY REQUESTS - LOCAL UI DEMO
// No server records are shown.
// =============================================

class _DemoMyRequestsScreen extends StatelessWidget {
  final String helpType;
  final String location;
  final DateTime preparedAt;

  const _DemoMyRequestsScreen({
    required this.helpType,
    required this.location,
    required this.preparedAt,
  });

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF071D4D);
    const teal = Color(0xFF009F9F);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FCFF),
      appBar: AppBar(
        title: const Text(
          'My Requests (Demo)',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        backgroundColor: const Color(0xFFF8FCFF),
        foregroundColor: teal,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 480,
            ),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Local Request Preview',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: navy,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'This is not a server request. '
                  'It is visible only in the current UI flow.',
                  style: TextStyle(
                    color: Color(0xFF55647A),
                  ),
                ),

                const SizedBox(height: 18),

                Card(
                  elevation: 2,
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFB07000),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Not sent',
                              style: TextStyle(
                                color: Color(0xFF966000),
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),

                        const Divider(height: 25),

                        Text(
                          'Help Type: $helpType',
                          style: const TextStyle(
                            fontSize: 15,
                            color: navy,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          'Location: ${location.trim().isEmpty ? "Not provided" : location}',
                          style: const TextStyle(
                            fontSize: 15,
                            color: navy,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          'Prepared: ${MaterialLocalizations.of(context).formatMediumDate(preparedAt)}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: navy,
                          ),
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'No server acknowledgment. '
                          'No dispatch has been confirmed.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF59697A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: teal,
                    minimumSize: const Size(
                      double.infinity,
                      50,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                  ),
                  label: const Text(
                    'Back to Request Preview',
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
