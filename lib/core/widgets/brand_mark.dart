import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';

/// The SitePay logo: ₹ on an emerald rounded square (the launcher icon).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Semantics(
      label: 'SitePay',
      image: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .28),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.heroA, c.heroC]),
          boxShadow: [BoxShadow(color: c.accent.withValues(alpha: .35), blurRadius: size * .4, spreadRadius: -size * .15, offset: Offset(0, size * .2))],
        ),
        child: Text('₹', style: TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w800, fontSize: size * .6, color: Colors.white, height: 1)),
      ),
    );
  }
}
