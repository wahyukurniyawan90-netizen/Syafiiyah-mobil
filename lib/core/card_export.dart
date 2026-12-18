import 'dart:convert';
import 'dart:typed_data';

/// Ekspor kartu pelajar siap cetak percetakan TANPA paket baru
/// (kompatibel Flutter lama Sandi): PDF ukuran kartu KTP CR80
/// (85,60 x 53,98 mm) berisi halaman depan+belakang tiap siswa,
/// dan ZIP berisi gambar PNG 1011x638 depan+belakang per siswa.
///
/// PDF/ZIP ditulis manual format standarnya: gambar PDF memakai
/// FlateDecode (zlib) dari kompresor DEFLATE kecil di bawah, ZIP
/// memakai metode simpan (PNG sudah terkompresi). Tidak ada
/// dependensi baru sehingga build Sandi tidak berubah.

/// Satu halaman PDF: piksel RGB mentah (3 byte/piksel, baris demi baris).
class CardPdfPage {
  const CardPdfPage(this.rgb, this.width, this.height);
  final Uint8List rgb;
  final int width;
  final int height;
}

const double _cr80WidthPt = 85.60 * 72 / 25.4; // 242,65 pt
const double _cr80HeightPt = 53.98 * 72 / 25.4; // 153,01 pt

/// PDF siap cetak: tiap halaman tepat seukuran kartu KTP CR80,
/// gambar memenuhi halaman (full bleed) agar percetakan tinggal cetak.
Uint8List buildCardsPdf(List<CardPdfPage> pages) {
  final out = BytesBuilder();
  final offsets = <int>[];
  void write(String s) => out.add(latin1.encode(s));
  void obj(int id, void Function() body) {
    while (offsets.length < id) {
      offsets.add(0);
    }
    offsets[id - 1] = out.length;
    write('$id 0 obj\n');
    body();
    write('\nendobj\n');
  }

  // Objek: 1 katalog, 2 halaman, lalu per halaman: page, content, image.
  final pageIds = [for (var i = 0; i < pages.length; i++) 3 + i * 3];
  write('%PDF-1.4\n%\u00E2\u00E3\u00CF\u00D3\n');
  obj(1, () => write('<< /Type /Catalog /Pages 2 0 R >>'));
  obj(
      2,
      () => write('<< /Type /Pages /Count ${pages.length} /Kids '
          '[${pageIds.map((id) => '$id 0 R').join(' ')}] >>'));
  for (var i = 0; i < pages.length; i++) {
    final page = pages[i];
    final pageId = pageIds[i];
    final contentId = pageId + 1;
    final imageId = pageId + 2;
    final w = _cr80WidthPt.toStringAsFixed(2);
    final h = _cr80HeightPt.toStringAsFixed(2);
    obj(
        pageId,
        () => write('<< /Type /Page /Parent 2 0 R '
            '/MediaBox [0 0 $w $h] '
            '/Resources << /XObject << /Im$i $imageId 0 R >> >> '
            '/Contents $contentId 0 R >>'));
    final content = 'q $w 0 0 $h 0 0 cm /Im$i Do Q';
    obj(contentId, () {
      write('<< /Length ${content.length} >>\nstream\n');
      write(content);
      write('\nendstream');
    });
    final compressed = zlibCompress(page.rgb);
    obj(imageId, () {
      write('<< /Type /XObject /Subtype /Image /Width ${page.width} '
          '/Height ${page.height} /ColorSpace /DeviceRGB '
          '/BitsPerComponent 8 /Filter /FlateDecode '
          '/Length ${compressed.length} >>\nstream\n');
      out.add(compressed);
      write('\nendstream');
    });
  }
  final xref = out.length;
  final count = 2 + pages.length * 3;
  write('xref\n0 ${count + 1}\n0000000000 65535 f \n');
  for (var i = 0; i < count; i++) {
    write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
  }
  write('trailer\n<< /Size ${count + 1} /Root 1 0 R >>\n'
      'startxref\n$xref\n%%EOF\n');
  return out.takeBytes();
}

/// ZIP standar (metode simpan, tanpa kompresi ulang) berisi [files]:
/// nama file -> isi byte. PNG sudah terkompresi jadi ukuran tetap wajar.
Uint8List buildZip(Map<String, Uint8List> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  final now = DateTime.now();
  final dosTime = (now.hour << 11) | (now.minute << 5) | (now.second ~/ 2);
  final dosDate = ((now.year - 1980) << 9) | (now.month << 5) | now.day;
  void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) =>
      b.add([v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);

  for (final entry in files.entries) {
    final name = utf8.encode(entry.key);
    final data = entry.value;
    final crc = crc32(data);
    final offset = out.length;
    u32(out, 0x04034b50);
    u16(out, 20); // versi
    u16(out, 0x0800); // nama UTF-8
    u16(out, 0); // metode simpan
    u16(out, dosTime);
    u16(out, dosDate);
    u32(out, crc);
    u32(out, data.length);
    u32(out, data.length);
    u16(out, name.length);
    u16(out, 0);
    out.add(name);
    out.add(data);

    u32(central, 0x02014b50);
    u16(central, 20);
    u16(central, 20);
    u16(central, 0x0800);
    u16(central, 0);
    u16(central, dosTime);
    u16(central, dosDate);
    u32(central, crc);
    u32(central, data.length);
    u32(central, data.length);
    u16(central, name.length);
    u16(central, 0); // extra
    u16(central, 0); // komentar
    u16(central, 0); // disk
    u16(central, 0); // atribut dalam
    u32(central, 0); // atribut luar
    u32(central, offset);
    central.add(name);
  }
  final centralStart = out.length;
  final centralBytes = central.takeBytes();
  out.add(centralBytes);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, files.length);
  u16(out, files.length);
  u32(out, centralBytes.length);
  u32(out, centralStart);
  u16(out, 0);
  return out.takeBytes();
}

final List<int> _crcTable = () {
  final table = List<int>.filled(256, 0);
  for (var i = 0; i < 256; i++) {
    var c = i;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    table[i] = c;
  }
  return table;
}();

int crc32(Uint8List data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

int _adler32(Uint8List data) {
  var a = 1, b = 0;
  for (final byte in data) {
    a = (a + byte) % 65521;
    b = (b + a) % 65521;
  }
  return (b << 16) | a;
}

/// Kompresi zlib (RFC 1950) dengan DEFLATE Huffman tetap (RFC 1951).
/// Cukup untuk gambar kartu yang banyak bidang warnanya rata.
Uint8List zlibCompress(Uint8List data) {
  final writer = _BitWriter();
  writer.bits(1, 1); // blok terakhir
  writer.bits(1, 2); // tipe Huffman tetap (01, bit terbalik urutan)
  _deflateFixed(data, writer);
  writer.align();
  final body = writer.takeBytes();
  final adler = _adler32(data);
  final out = BytesBuilder()
    ..add([0x78, 0x9C])
    ..add(body)
    ..add([
      (adler >> 24) & 0xFF,
      (adler >> 16) & 0xFF,
      (adler >> 8) & 0xFF,
      adler & 0xFF
    ]);
  return out.takeBytes();
}

class _BitWriter {
  final BytesBuilder _out = BytesBuilder();
  int _acc = 0;
  int _bits = 0;

  /// Tulis [count] bit dari [value], bit terendah dulu (DEFLATE).
  void bits(int value, int count) {
    _acc |= value << _bits;
    _bits += count;
    while (_bits >= 8) {
      _out.addByte(_acc & 0xFF);
      _acc >>= 8;
      _bits -= 8;
    }
  }

  /// Kode Huffman ditulis bit tertinggi dulu.
  void code(int value, int count) {
    var reversed = 0;
    for (var i = 0; i < count; i++) {
      reversed = (reversed << 1) | ((value >> i) & 1);
    }
    bits(reversed, count);
  }

  void align() {
    if (_bits > 0) {
      _out.addByte(_acc & 0xFF);
      _acc = 0;
      _bits = 0;
    }
  }

  Uint8List takeBytes() => _out.takeBytes();
}

// Tabel panjang salinan DEFLATE (kode 257..285).
const _lengthBase = [
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  11,
  13,
  15,
  17,
  19,
  23,
  27,
  31,
  35,
  43,
  51,
  59,
  67,
  83,
  99,
  115,
  131,
  163,
  195,
  227,
  258
];
const _lengthExtra = [
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  1,
  1,
  1,
  1,
  2,
  2,
  2,
  2,
  3,
  3,
  3,
  3,
  4,
  4,
  4,
  4,
  5,
  5,
  5,
  5,
  0
];
const _distBase = [
  1,
  2,
  3,
  4,
  5,
  7,
  9,
  13,
  17,
  25,
  33,
  49,
  65,
  97,
  129,
  193,
  257,
  385,
  513,
  769,
  1025,
  1537,
  2049,
  3073,
  4097,
  6145,
  8193,
  12289,
  16385,
  24577
];
const _distExtra = [
  0,
  0,
  0,
  0,
  1,
  1,
  2,
  2,
  3,
  3,
  4,
  4,
  5,
  5,
  6,
  6,
  7,
  7,
  8,
  8,
  9,
  9,
  10,
  10,
  11,
  11,
  12,
  12,
  13,
  13
];

void _literal(_BitWriter w, int symbol) {
  if (symbol < 144) {
    w.code(0x30 + symbol, 8);
  } else if (symbol < 256) {
    w.code(0x190 + symbol - 144, 9);
  } else if (symbol < 280) {
    w.code(symbol - 256, 7);
  } else {
    w.code(0xC0 + symbol - 280, 8);
  }
}

void _deflateFixed(Uint8List data, _BitWriter w) {
  const hashSize = 1 << 15;
  final head = Int32List(hashSize)..fillRange(0, hashSize, -1);
  final prev = Int32List(data.length);
  int hashAt(int i) =>
      ((data[i] << 10) ^ (data[i + 1] << 5) ^ data[i + 2]) & (hashSize - 1);

  var i = 0;
  while (i < data.length) {
    var bestLen = 0;
    var bestDist = 0;
    if (i + 3 <= data.length) {
      var candidate = head[hashAt(i)];
      var tries = 0;
      while (candidate >= 0 && i - candidate <= 32768 && tries < 48) {
        var len = 0;
        final maxLen = (data.length - i) > 258 ? 258 : data.length - i;
        while (len < maxLen && data[candidate + len] == data[i + len]) {
          len++;
        }
        if (len > bestLen) {
          bestLen = len;
          bestDist = i - candidate;
          if (len >= 258) break;
        }
        candidate = prev[candidate];
        tries++;
      }
    }
    if (bestLen >= 3) {
      var code = 0;
      while (code < 28 &&
          !(bestLen >= _lengthBase[code] && bestLen < _lengthBase[code + 1])) {
        code++;
      }
      if (bestLen == 258) code = 28;
      _literal(w, 257 + code);
      if (_lengthExtra[code] > 0) {
        w.bits(bestLen - _lengthBase[code], _lengthExtra[code]);
      }
      var dcode = 0;
      while (dcode < 29 &&
          !(bestDist >= _distBase[dcode] && bestDist < _distBase[dcode + 1])) {
        dcode++;
      }
      w.code(dcode, 5);
      if (_distExtra[dcode] > 0) {
        w.bits(bestDist - _distBase[dcode], _distExtra[dcode]);
      }
      // Daftarkan posisi yang dilewati agar rujukan berikutnya kaya,
      // tapi batasi agar gambar besar tetap cepat.
      final end = i + bestLen;
      for (var j = i; j < end && j + 3 <= data.length; j++) {
        final h = hashAt(j);
        prev[j] = head[h];
        head[h] = j;
      }
      i = end;
    } else {
      _literal(w, data[i]);
      if (i + 3 <= data.length) {
        final h = hashAt(i);
        prev[i] = head[h];
        head[h] = i;
      }
      i++;
    }
  }
  _literal(w, 256); // akhir blok
}
