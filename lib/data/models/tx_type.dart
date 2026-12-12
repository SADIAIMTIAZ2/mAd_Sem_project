enum TxType {
  income,
  expense;

  String get label => this == TxType.income ? 'Income' : 'Expense';

  static TxType parse(String? value) =>
      value == 'income' ? TxType.income : TxType.expense;
}
