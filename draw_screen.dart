import 'dart:developer' as developer;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/parametros_model.dart';
import '../services/geometria_service.dart';
import '../utils/image_canvas_fit.dart';
import 'processamento_quadras_screen.dart';

class DrawScreen extends StatefulWidget {
  final File imagem;
  final double escala;
  final ParametrosCidade parametros;

  const DrawScreen({
    super.key,
    required this.imagem,
    required this.escala,
    required this.parametros,
  });

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  late ui.Image _imagemCarregada;
  List<Point> _perimetro = [];
  /// Polilinhas APP (10 m de faixa sem lotes; vias podem cruzar). Cada lista e um corredor.
  List<List<Point>> _appPolylines = [];
  List<Point> _ruaObrigatoria = [];
  String _modo = 'perimetro';
  bool _perimetroFechado = false;
  bool _imagemCarregadaOk = false;

  @override
  void initState() {
    super.initState();
    _carregarImagem();
  }

  Future<void> _carregarImagem() async {
    try {
      final bytes = await widget.imagem.readAsBytes();
      final image = await decodeImageFromList(bytes);
      setState(() {
        _imagemCarregada = image;
        _imagemCarregadaOk = true;
      });
    } catch (e, st) {
      developer.log('Erro ao carregar imagem', error: e, stackTrace: st);
    }
  }

  void _adicionarPonto(Offset offset, Size canvasSize) {
    if (!_imagemCarregadaOk) return;
    final fit = ImageCanvasFit.contain(canvasSize, _imagemCarregada.width, _imagemCarregada.height);
    final imgPt = fit.canvasToImage(offset);
    setState(() {
      if (_modo == 'perimetro' && !_perimetroFechado) {
        _perimetro.add(imgPt);
      } else if (_modo == 'app') {
        if (_appPolylines.isEmpty) {
          _appPolylines.add([imgPt]);
        } else {
          _appPolylines.last.add(imgPt);
        }
      } else if (_modo == 'rua') {
        _ruaObrigatoria.add(imgPt);
      }
    });
  }

  void _desfazer() {
    setState(() {
      if (_modo == 'perimetro' && _perimetro.isNotEmpty) {
        _perimetro.removeLast();
        _perimetroFechado = false;
      } else if (_modo == 'app' && _appPolylines.isNotEmpty) {
        if (_appPolylines.last.isNotEmpty) {
          _appPolylines.last.removeLast();
        }
        if (_appPolylines.isNotEmpty && _appPolylines.last.isEmpty) {
          _appPolylines.removeLast();
        }
      } else if (_modo == 'rua' && _ruaObrigatoria.isNotEmpty) {
        _ruaObrigatoria.removeLast();
      }
    });
  }

  void _fecharPoligono() {
    if (_modo == 'perimetro' && _perimetro.length >= 3 && !_perimetroFechado) {
      setState(() {
        _perimetroFechado = true;
      });
    }
  }

  void _novoApp() {
    setState(() {
      _appPolylines.add([]);
    });
  }

  void _proximoClicado() {
    if (!_perimetroFechado || _ruaObrigatoria.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feche o perímetro e desenhe a rua obrigatória')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProcessamentoQuadrasScreen(
          imagemTerreno: widget.imagem,
          perimetro: _perimetro,
          appPolylines: _appPolylines,
          ruaObrigatoria: _ruaObrigatoria,
          escala: widget.escala,
          parametros: widget.parametros,
          areaTotal: GeometriaService.calcularArea(_perimetro),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('2. Perímetro, APP (10 m) e rua'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final alturaControles = constraints.maxHeight * 0.18;
          final alturaCanvas = constraints.maxHeight - alturaControles - 70;

          return Column(
            children: [
              Container(
                height: alturaControles,
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ElevatedButton(
                            onPressed: () => setState(() => _modo = 'perimetro'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _modo == 'perimetro' ? Colors.blue : Colors.grey,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            child: const Text('Perimetro', style: TextStyle(fontSize: 11)),
                          ),
                          ElevatedButton(
                            onPressed: () => setState(() => _modo = 'app'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _modo == 'app' ? Colors.deepPurple : Colors.grey,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            child: const Text('APP 10 m', style: TextStyle(fontSize: 11)),
                          ),
                          ElevatedButton(
                            onPressed: () => setState(() => _modo = 'rua'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _modo == 'rua' ? Colors.blue : Colors.grey,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            child: const Text('Rua obrigatoria', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'APP: faixa de ${GeometriaService.appCorridorWidthMetros.toStringAsFixed(0)} m sem lotes (so vias). Opcional.',
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton(
                            onPressed: _desfazer,
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                            child: const Text('Desfazer', style: TextStyle(fontSize: 10)),
                          ),
                          ElevatedButton(
                            onPressed: _fecharPoligono,
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                            child: const Text('Fechar perimetro', style: TextStyle(fontSize: 10)),
                          ),
                          if (_modo == 'app')
                            ElevatedButton(
                              onPressed: _novoApp,
                              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                              child: const Text('Novo APP', style: TextStyle(fontSize: 10)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'P:${_perimetro.length} | APP:${_appPolylines.where((e) => e.length >= 2).length} tracos | Rua:${_ruaObrigatoria.length}',
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                height: alturaCanvas,
                color: Colors.grey[200],
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                    return GestureDetector(
                      onTapDown: (details) => _adicionarPonto(details.localPosition, canvasSize),
                      child: _imagemCarregadaOk
                          ? CustomPaint(
                              painter: DesenhoPainter(
                                imagem: _imagemCarregada,
                                perimetro: _perimetro,
                                appPolylines: _appPolylines,
                                ruaObrigatoria: _ruaObrigatoria,
                                perimetroFechado: _perimetroFechado,
                              ),
                              child: Container(),
                            )
                          : const Center(child: CircularProgressIndicator()),
                    );
                  },
                ),
              ),
              Container(
                height: 70,
                color: Colors.white,
                padding: const EdgeInsets.all(10),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _proximoClicado,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                    child: const Text('Proximo', style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class DesenhoPainter extends CustomPainter {
  final ui.Image imagem;
  final List<Point> perimetro;
  final List<List<Point>> appPolylines;
  final List<Point> ruaObrigatoria;
  final bool perimetroFechado;

  DesenhoPainter({
    required this.imagem,
    required this.perimetro,
    required this.appPolylines,
    required this.ruaObrigatoria,
    required this.perimetroFechado,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fit = ImageCanvasFit.contain(size, imagem.width, imagem.height);
    fit.withImageSpace(canvas, (ic) {
      ic.drawImage(imagem, Offset.zero, Paint());
    });

    if (perimetro.isNotEmpty) {
      final paint = Paint()
        ..color = Colors.blue
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;

      final path = Path();
      final o0 = fit.imageToCanvas(perimetro[0]);
      path.moveTo(o0.dx, o0.dy);
      for (var i = 1; i < perimetro.length; i++) {
        final o = fit.imageToCanvas(perimetro[i]);
        path.lineTo(o.dx, o.dy);
      }
      if (perimetroFechado) {
        path.close();
      }
      canvas.drawPath(path, paint);

      for (var p in perimetro) {
        final o = fit.imageToCanvas(p);
        canvas.drawCircle(o, 4, Paint()..color = Colors.blue);
      }
    }

    for (var app in appPolylines) {
      if (app.isEmpty) continue;
      final paint = Paint()
        ..color = Colors.deepPurple
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke;

      final path = Path();
      final a0 = fit.imageToCanvas(app[0]);
      path.moveTo(a0.dx, a0.dy);
      for (var i = 1; i < app.length; i++) {
        final a = fit.imageToCanvas(app[i]);
        path.lineTo(a.dx, a.dy);
      }
      canvas.drawPath(path, paint);
      for (var p in app) {
        final o = fit.imageToCanvas(p);
        canvas.drawCircle(o, 4, Paint()..color = Colors.deepPurpleAccent);
      }
    }

    if (ruaObrigatoria.isNotEmpty) {
      final paint = Paint()
        ..color = Colors.orange
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke;

      final path = Path();
      final u0 = fit.imageToCanvas(ruaObrigatoria[0]);
      path.moveTo(u0.dx, u0.dy);
      for (var i = 1; i < ruaObrigatoria.length; i++) {
        final u = fit.imageToCanvas(ruaObrigatoria[i]);
        path.lineTo(u.dx, u.dy);
      }
      canvas.drawPath(path, paint);

      for (var p in ruaObrigatoria) {
        final o = fit.imageToCanvas(p);
        canvas.drawCircle(o, 4, Paint()..color = Colors.orange);
      }
    }
  }

  @override
  bool shouldRepaint(DesenhoPainter oldDelegate) => true;
}
