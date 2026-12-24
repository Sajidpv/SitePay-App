import 'number_format.dart';

/// `₹1,05,000` for a number (re-export point so widgets import one UI helper).
String moneyStr(num n) => inr(n);
