enum DewIapProduct {
  dew10(productId: 'com.dongwon.gratefulday.dew_10', dewAmount: 10);

  const DewIapProduct({required this.productId, required this.dewAmount});

  final String productId;
  final int dewAmount;

  static DewIapProduct? fromProductId(String productId) {
    for (final value in DewIapProduct.values) {
      if (value.productId == productId) {
        return value;
      }
    }
    return null;
  }
}
