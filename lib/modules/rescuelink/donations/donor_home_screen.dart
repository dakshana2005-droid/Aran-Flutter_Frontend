import 'package:flutter/material.dart';

class DonorHomeScreen extends StatefulWidget {
  const DonorHomeScreen({
    super.key,
    this.area = 'Mannar',
    this.onContinueDonation,
    this.onOfferSupplies,
    this.onNotifications,
    this.onChangeArea,
    this.onSeeMore,
    this.onDonations,
    this.onProfile,
  });

  final String area;
  final ValueChanged<List<String>>? onContinueDonation;
  final VoidCallback? onOfferSupplies;
  final VoidCallback? onNotifications;
  final VoidCallback? onChangeArea;
  final VoidCallback? onSeeMore;
  final VoidCallback? onDonations;
  final VoidCallback? onProfile;

  @override
  State<DonorHomeScreen> createState() => _DonorHomeScreenState();
}

class _DonorHomeScreenState extends State<DonorHomeScreen> {
  static const _background = Color(0xFFC8F0ED);
  static const _mint = Color(0xFF7ED3D1);
  static const _blue = Color(0xFF49B6E5);
  static const _teal = Color(0xFF0A6D78);
  static const _navy = Color(0xFF0B2545);
  static const _secondary = Color(0xFF4A5568);

  // Add your illustration files to this folder.
static const _logoAsset = 'assets/images/rescuelink_logo.png';
static const _foodAsset = 'assets/images/food_packs.png';
static const _waterAsset = 'assets/images/water_bottles.png';
static const _suppliesAsset = 'assets/images/offer_supplies.png';

  final Set<String> _selected = {
    'Food packs',
    'Drinking water',
  };

  void _toggle(String item) {
    setState(() {
      if (!_selected.add(item)) {
        _selected.remove(item);
      }
    });
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _open(VoidCallback? callback, String name) {
    if (callback != null) {
      callback();
    } else {
      _message('$name is not connected yet.');
    }
  }

  void _continue() {
    if (_selected.isEmpty) return;

    if (widget.onContinueDonation != null) {
      widget.onContinueDonation!(
        List<String>.unmodifiable(_selected),
      );
    } else {
      _message('Donation list is not connected yet.');
    }
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: const Color(0xFFE1F1F0),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x160A6D78),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
        BoxShadow(
          color: Color(0x080A6D78),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
           body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFD7F5F2),
              _background,
              Color(0xFFBDECE8),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _header(20),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SizedBox(
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: constraints.maxWidth,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  10,
                                  16,
                                  14,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Nearby Needs',
                                      style: TextStyle(
                                        color: _navy,
                                        fontSize: 29,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _areaSelector(),
                                    const SizedBox(height: 14),
                                    _needCard(
                                      title: 'Food packs',
                                      quantity: '20 packs needed',
                                      asset: _foodAsset,
                                      fallback:
                                          Icons.inventory_2_outlined,
                                      compact: true,
                                    ),
                                    const SizedBox(height: 12),
                                    _needCard(
                                      title: 'Drinking water',
                                      quantity: '50 bottles needed',
                                      asset: _waterAsset,
                                      fallback: Icons.water_drop_outlined,
                                      compact: true,
                                    ),
                                    Center(
                                      child: TextButton(
                                        onPressed: () => _open(
                                          widget.onSeeMore,
                                          'More needs',
                                        ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: _teal,
                                          minimumSize:
                                              const Size(120, 44),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'See more',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight:
                                                    FontWeight.w700,
                                              ),
                                            ),
                                            SizedBox(width: 5),
                                            Icon(
                                              Icons.keyboard_arrow_down,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    _suppliesCard(true),
                                    const SizedBox(height: 14),
                                    _continueButton(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

    Widget _header(double padding) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          // Right-side buttons-oda width-ai balance pannum.
          const SizedBox(width: 96),

          const Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'RescueLink ',
                        style: TextStyle(color: _navy),
                      ),
                      TextSpan(
                        text: 'LK',
                        style: TextStyle(color: _teal),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
            ),
          ),

          // Cart — notification-kku munnadi.
          SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Donation list',
              onPressed: _selected.isEmpty
                  ? () => _message('Select an item to donate.')
                  : _continue,
              icon: Badge(
                isLabelVisible: _selected.isNotEmpty,
                backgroundColor: _blue,
                textColor: Colors.white,
                label: Text('${_selected.length}'),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  color: _teal,
                  size: 26,
                ),
              ),
            ),
          ),

          SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Notifications',
              onPressed: () => _open(
                widget.onNotifications,
                'Notifications',
              ),
              icon: const Icon(
                Icons.notifications,
                color: _teal,
                size: 27,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _areaSelector() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: _mint.withAlpha(145),
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () => _open(widget.onChangeArea, 'Area selection'),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 11,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on,
                  size: 23,
                  color: _teal,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.area,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.keyboard_arrow_down,
                  color: _navy,
                  size: 23,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _illustration({
    required String asset,
    required IconData fallback,
    required double width,
    required double height,
  }) {
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE2FAF7),
            _background,
            _mint,
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              fallback,
              size: width * 0.55,
              color: _teal,
            );
          },
        ),
      ),
    );
  }

  Widget _needCard({
    required String title,
    required String quantity,
    required String asset,
    required IconData fallback,
    required bool compact,
  }) {
    final selected = _selected.contains(title);

    return Semantics(
      label: title,
      checked: selected,
      child: Container(
        decoration: _cardDecoration(),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _toggle(title),
            child: Padding(
              padding: EdgeInsets.all(compact ? 12 : 14),
              child: Row(
                children: [
                  _illustration(
                    asset: asset,
                    fallback: fallback,
                    width: compact ? 66 : 80,
                    height: compact ? 88 : 100,
                  ),
                  Container(
                    width: 1.5,
                    height: 82,
                    margin: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 12,
                    ),
                    color: _background,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: _navy,
                            fontSize: compact ? 18 : 20,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Mannar Relief Centre',
                          style: TextStyle(
                            color: _secondary,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '2.4 km away',
                          style: TextStyle(
                            color: _secondary,
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          quantity,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected ? _teal : Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: selected
                            ? _teal
                            : const Color(0xFF9CAFB7),
                        width: 1.5,
                      ),
                      boxShadow: selected
                          ? const [
                              BoxShadow(
                                color: Color(0x220A6D78),
                                blurRadius: 7,
                                offset: Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 21,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _suppliesCard(bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _illustration(
            asset: _suppliesAsset,
            fallback: Icons.volunteer_activism_outlined,
            width: compact ? 66 : 80,
            height: compact ? 112 : 130,
          ),
          Container(
            width: 1.5,
            height: 110,
            margin: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
            ),
            color: _background,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'I have supplies',
                  style: TextStyle(
                    color: _navy,
                    fontSize: compact ? 19 : 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Offer items for any nearby relief centre to accept.',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_mint, _blue],
                    ),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: TextButton(
                    onPressed: () => _open(
                      widget.onOfferSupplies,
                      'Offer supplies',
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: _navy,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Offer supplies →',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _continueButton() {
    final enabled = _selected.isNotEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: enabled
            ? const LinearGradient(
                colors: [
                  Color(0xFF098F96),
                  _teal,
                ],
              )
            : null,
        color: enabled ? null : const Color(0xFF9BBFBE),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0x200A6D78),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: TextButton(
        onPressed: enabled ? _continue : null,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: const Color(0xFFF2F7F7),
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: const Text(
          'Continue donation →',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }

  Widget _bottomNavigation() {
    return ColoredBox(
      color: _background,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x120A6D78),
                  blurRadius: 18,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _navItem(
                      label: 'Home',
                      icon: Icons.home_rounded,
                      active: true,
                      onTap: () {},
                    ),
                    _navItem(
                      label: 'Donations',
                      icon: Icons.fact_check_outlined,
                      onTap: () => _open(
                        widget.onDonations,
                        'My donations',
                      ),
                    ),
                    _navItem(
                      label: 'Profile',
                      icon: Icons.person_outline_rounded,
                      onTap: () => _open(
                        widget.onProfile,
                        'Profile',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
  }) {
    final color = active ? _teal : _secondary;

    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 4,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 27),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight:
                          active ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 36,
                    height: 3,
                    decoration: BoxDecoration(
                      color: active ? _mint : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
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