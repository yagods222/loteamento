import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:ui' as ui;
import '../models/parametros_model.dart';
import 'draw_screen.dart';

class CalibrationScreen extends StatefulWidget {
  final ParametrosCidade parametros;

  const CalibrationScreen({Key? key, required this.parametros}) : super(key: key);

  @override
  _CalibrationScreenState createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  File? _imagemSelecionada;
  late ui.Image _imagemCarregada;
  bool _imagemCarregadaOk = false;

  Offset? _ponto1;
  Offset? _ponto2;
  TextEditingController _distanciaController = TextEditingController();
  double _escala = 0.0;

  Future<void> _selecionarImagem() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        _imagemSelecionada = File(picked.path);
      });
      await _carregarImagem();
    }
  }

  Future<void> _carregarImagem() async {
    try {
      final bytes = await _imagemSelecionada!.readAsBytes();
      final image = await decodeImageFromList(bytes);
      setState(() {
        _imagemCarregada = image;
        _imagemCarregadaOk = true;
      });
    } catch (e, st) {
      developer.log('Erro ao carregar imagem', error: e, stackTrace: st);
      _mostrarErro('Erro ao carregar imagem');
    }
  }

  void _onCanvasTap(Offset offset) {
    setState(() {
      if (_ponto1 == null) {
        _ponto1 = offset;
      } else if (_ponto2 == null) {
        _ponto2 = offset;
      }
    });
  }

  void _calcularEscala() {
    if (_ponto1 == null || _ponto2 == null || _distanciaController.text.isEmpty) {
      _mostrarErro('Marque dois pontos e digite a distância em metros');
      return;
    }

    try {
      final dx = _ponto2!.dx - _ponto1!.dx;
      final dy = _ponto2!.dy - _ponto1!.dy;
      final pixelDistance = sqrt(dx * dx + dy * dy);

      final metrosReais = double.parse(_distanciaController.text);

      setState(() {
        _escala = metrosReais / pixelDistance;
      });

      developer.log(
        'Calibracao: px=${pixelDistance.toStringAsFixed(2)} m=$metrosReais escala=${_escala.toStringAsFixed(8)} m/px',
        name: 'Calibration',
      );
    } catch (e) {
      _mostrarErro('Erro ao calcular escala. Verifique os valores.');
    }
  }

  void _confirmarEscala() {
    if (_escala <= 0) {
      _mostrarErro('Calibre a escala primeiro');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DrawScreen(
          imagem: _imagemSelecionada!,
          escala: _escala,
          parametros: widget.parametros,
        ),
      ),
    );
  }

  void _resetarPontos() {
    setState(() {
      _ponto1 = null;
      _ponto2 = null;
      _distanciaController.clear();
      _escala = 0.0;
    });
  }

  void _mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('1. Calibração de Escala')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final alturaCanvas = constraints.maxHeight * 0.65;
          final alturaControles = constraints.maxHeight * 0.35;

          return Column(
            children: [
              Container(
                height: alturaCanvas,
                color: Colors.grey[200],
                child: _imagemCarregadaOk
                    ? GestureDetector(
                        onTapDown: (details) => _onCanvasTap(details.localPosition),
                        child: CustomPaint(
                          painter: CalibrationPainter(
                            imagem: _imagemCarregada,
                            ponto1: _ponto1,
                            ponto2: _ponto2,
                          ),
                          child: Container(),
                        ),
                      )
                    : Center(
                        child: ElevatedButton.icon(
                          onPressed: _selecionarImagem,
                          icon: const Icon(Icons.image),
                          label: const Text('Selecionar Imagem'),
                        ),
                      ),
              ),
              Container(
                height: alturaControles,
                color: Colors.white,
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_imagemCarregadaOk) ...[
                        Text('Pontos marcados: ${_ponto1 != null ? 1 : 0} / 2',
                            style: const TextStyle(fontSize: 14)),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _distanciaController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Distância Real (metros)',
                            hintText: 'Ex: 200',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton(
                              onPressed: _calcularEscala,
                              child: const Text('Calcular Escala'),
                            ),
                            ElevatedButton(
                              onPressed: _resetarPontos,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                              child: const Text('Resetar'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_escala > 0)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.green[50],
                              border: Border.all(color: Colors.green),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Escala: ${_escala.toStringAsFixed(8)} metros/pixel',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _escala > 0 ? _confirmarEscala : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text(
                              'Próximo: Desenhar →',
                              style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ],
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

class CalibrationPainter extends CustomPainter {
  final ui.Image imagem;
  final Offset? ponto1;
  final Offset? ponto2;

  CalibrationPainter({
    required this.imagem,
    this.ponto1,
    this.ponto2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImage(imagem, Offset.zero, Paint());

    if (ponto1 != null) {
      canvas.drawCircle(ponto1!, 8, Paint()..color = Colors.red);
      canvas.drawCircle(ponto1!, 6, Paint()..color = Colors.white..strokeWidth = 2..style = PaintingStyle.stroke);
    }

    if (ponto2 != null) {
      canvas.drawCircle(ponto2!, 8, Paint()..color = Colors.blue);
      canvas.drawCircle(ponto2!, 6, Paint()..color = Colors.white..strokeWidth = 2..style = PaintingStyle.stroke);
    }

    if (ponto1 != null && ponto2 != null) {
      canvas.drawLine(ponto1!, ponto2!, Paint()..color = Colors.yellow..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}