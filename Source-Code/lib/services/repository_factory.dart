import 'package:flutter/foundation.dart';

import 'craft_repository.dart';
import 'prefs_craft_repository.dart';
import 'sqlite_craft_repository.dart';

CraftRepository createCraftRepository() {
  if (kIsWeb) {
    return PrefsCraftRepository();
  }
  return SqliteCraftRepository();
}
