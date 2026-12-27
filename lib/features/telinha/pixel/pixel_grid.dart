import 'package:flutter/widgets.dart';

/// Grade de pixels da Home Pixel.
///
/// Cada célula guarda uma letra de cor (ou null = transparente). A cena é
/// redesenhada a cada quadro da animação, então a grade é barata de montar:
/// uma lista plana de `w * h` posições.
class PixelGrid {
  PixelGrid(this.w, this.h) : cells = List<String?>.filled(w * h, null);

  final int w;
  final int h;
  final List<String?> cells;

  String? at(int x, int y) {
    if (x < 0 || y < 0 || x >= w || y >= h) return null;
    return cells[y * w + x];
  }

  void set(num x, num y, String c) {
    final xi = x.round();
    final yi = y.round();
    if (xi < 0 || yi < 0 || xi >= w || yi >= h) return;
    cells[yi * w + xi] = c;
  }

  /// Carimba um sprite (lista de linhas; `.` = transparente) em (x, y).
  void stamp(List<String> sprite, num x, num y) {
    final x0 = x.round();
    final y0 = y.round();
    for (var j = 0; j < sprite.length; j++) {
      final line = sprite[j];
      for (var i = 0; i < line.length; i++) {
        final c = line[i];
        if (c != '.') set(x0 + i, y0 + j, c);
      }
    }
  }
}

/// Pinta uma [PixelGrid] com uma paleta letra → cor.
///
/// Junta pixels vizinhos da mesma cor em retângulos horizontais, para não
/// desenhar milhares de quadradinhos soltos por quadro.
class PixelGridPainter extends CustomPainter {
  PixelGridPainter({
    required this.grid,
    required this.palette,
    required this.version,
    this.fit = PixelFit.contain,
  });

  final PixelGrid grid;
  final Map<String, Color> palette;

  /// Muda a cada quadro; é o que decide se precisa repintar.
  final int version;
  final PixelFit fit;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / grid.w;
    final sy = size.height / grid.h;
    final double cell;
    double ox = 0;
    double oy = 0;
    if (fit == PixelFit.cover) {
      cell = sx > sy ? sx : sy;
      ox = (size.width - grid.w * cell) / 2;
      oy = (size.height - grid.h * cell) / 2;
      canvas.clipRect(Offset.zero & size);
    } else {
      cell = sx < sy ? sx : sy;
      ox = (size.width - grid.w * cell) / 2;
      oy = (size.height - grid.h * cell) / 2;
    }
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < grid.h; y++) {
      var x = 0;
      while (x < grid.w) {
        final c = grid.cells[y * grid.w + x];
        if (c == null) {
          x++;
          continue;
        }
        var n = 1;
        while (x + n < grid.w && grid.cells[y * grid.w + x + n] == c) {
          n++;
        }
        final color = palette[c];
        if (color != null) {
          paint.color = color;
          // +0.5 fecha as frestas de arredondamento entre linhas.
          canvas.drawRect(
            Rect.fromLTWH(ox + x * cell, oy + y * cell, n * cell + .5,
                cell + .5),
            paint,
          );
        }
        x += n;
      }
    }
  }

  @override
  bool shouldRepaint(PixelGridPainter old) =>
      old.version != version || old.grid != grid || old.fit != fit;
}

/// `contain` encaixa a grade inteira; `cover` preenche e corta as sobras
/// (igual ao `preserveAspectRatio="xMidYMid slice"` do desenho).
enum PixelFit { contain, cover }

/// Ícone de pixel (`#` = pintado) numa cor só.
class PixelIcon extends StatelessWidget {
  const PixelIcon(this.rows, {super.key, required this.color, this.cell = 2.4});

  final List<String> rows;
  final Color color;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final w = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    final grid = PixelGrid(w, rows.length);
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        if (rows[y][x] == '#') grid.set(x, y, '#');
      }
    }
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(w * cell, rows.length * cell),
        painter: PixelGridPainter(
          grid: grid,
          palette: {'#': color},
          version: color.toARGB32(),
        ),
      ),
    );
  }
}
