/// Checkout банка можно открыть только по https и только на хосте провайдера.
bool isSafeCheckoutUrl(String raw) {
  final uri = Uri.tryParse(raw);
  if (uri == null || !uri.hasScheme || uri.scheme != 'https') return false;
  if (uri.userInfo.isNotEmpty || uri.host.isEmpty) return false;

  final host = uri.host.toLowerCase();
  const suffixes = ['smartpay.tj', 'alif.tj', 'dc.tj', 'eskhata.com'];
  return suffixes.any((suffix) => host == suffix || host.endsWith('.$suffix'));
}
