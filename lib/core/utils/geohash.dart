const _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

String encodeGeohash(double lat, double lng, {int precision = 6}) {
  int idx = 0, bit = 0;
  bool evenBit = true;
  final buf = StringBuffer();
  double latMin = -90, latMax = 90, lngMin = -180, lngMax = 180;
  while (buf.length < precision) {
    if (evenBit) {
      final mid = (lngMin + lngMax) / 2;
      if (lng >= mid) { idx = (idx << 1) + 1; lngMin = mid; } else { idx = idx << 1; lngMax = mid; }
    } else {
      final mid = (latMin + latMax) / 2;
      if (lat >= mid) { idx = (idx << 1) + 1; latMin = mid; } else { idx = idx << 1; latMax = mid; }
    }
    evenBit = !evenBit;
    if (++bit == 5) { buf.write(_base32[idx]); bit = 0; idx = 0; }
  }
  return buf.toString();
}
