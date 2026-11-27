import 'package:flutter/material.dart';

import 'theme.dart';

// The 6 icons a place can have. A place stores the position (0 to 5).
const cuedoPlaceIcons = <IconData>[
  Icons.place,
  Icons.home_rounded,
  Icons.school,
  Icons.shopping_cart,
  Icons.restaurant,
  Icons.work,
];

// Safe lookups: a bad number never crashes, it falls back to the first one.
IconData placeIcon(int index) =>
    cuedoPlaceIcons[index >= 0 && index < cuedoPlaceIcons.length ? index : 0];

Color placeColor(int index) =>
    cuedoTileColors[index >= 0 && index < cuedoTileColors.length ? index : 0];
