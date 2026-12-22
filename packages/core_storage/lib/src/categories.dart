/// Short, fixed list of expense categories. Names are translated in the UI.
enum ExpenseCategory {
  food,
  transport,
  lodging,
  shopping,
  leisure,
  other;

  /// The category stored under [name], or [other] when it is unknown.
  static ExpenseCategory fromName(String name) {
    for (final category in values) {
      if (category.name == name) return category;
    }
    return other;
  }
}
