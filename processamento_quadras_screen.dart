import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/parametros_model.dart';
import '../models/quadra_model.dart';
import '../services/gemini_lotes_layout_service.dart';
import '../services/gemini_service.dart';
import '../services/geometria_service.dart';
import '../services/ia_lotes_service.dart';
import '../services/loteamento_preview_service.dart';
import '../services/malha_ruas_isolate.dart';
import 'resultado_quadras_screen.dart';

class ProcessamentoQuadrasScreen extends StatefulWidget {
  final File imagemTerreno;
  final List<Point> perimetro;
  final List<List<Point>> appPolylines;
  final List<Point> ruaObrigatoria;
  final double escala;
  final ParametrosCidade parametros;
  final double areaTotal;

  const ProcessamentoQuadrasScreen({
    super.key,
    required this.imagemTerreno,
    required this.perimetro,
    required this.appPolylines,
    required this.ruaObrigatoria,
    required this.escala,
    required this.parametros,
    required this.areaTotal,
  });

  @override
  State<ProcessamentoQuadrasScreen> createState() => _ProcessamentoQuadrasScreenState();
}

class _ProcessamentoQuadrasScreenState extends State<ProcessamentoQuadrasScreen> {
  late List<Quadra> _quadras;
  int _totalQuadras = 0;
  String _mensagem = 'Gerando malha de ruas...';
  Map<String, dynamic>? _analiseGemini;

  Map<String, dynamic> _payloadMalha() {
    return {
      'perimetro': widget.perimetro.map((p) => [p.x, p.y]).toList(),
      'app': widget.appPolylines.map((pl) => pl.map((p) => [p.x, p.y]).toList()).toList(),
      'rua': widget.ruaObrigatoria.map((p) => [p.x, p.y]).toList(),
      'escala': widget.escala,
      'parametros': widget.parametros.toMap(),
    };
  }

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  void _iniciar() async {
    try {
      if (!mounted) return;
      setState(() => _mensagem = 'Gerando malha de ruas (em segundo plano)...');

      final rawQuadras = await compute(malhaEmIsolate, _payloadMalha());
      _quadras = rawQuadras.map((m) => Quadra.fromMap(Map<String, dynamic>.from(m))).toList();

      await Future<void>.delayed(Duration.zero);
      await SchedulerBinding.instance.endOfFrame;

      if (!mounted) return;
      setState(() {
        _totalQuadras = _quadras.length;
        _mensagem = 'Malha gerada: $_totalQuadras quadras\n\nAnalise Gemini (resumo)...';
      });

      final gemini = GeminiService();
      final areaApp = widget.areaTotal -
          _quadras.fold<double>(0, (sum, q) => sum + q.areaQuadra);

      _analiseGemini = await gemini.otimizarLoteamento(
        quadras: _quadras,
        parametros: widget.parametros,
        areaTotal: widget.areaTotal,
        areaAppTotal: areaApp,
      );

      if (!mounted) return;
      developer.log('Analise Gemini: $_analiseGemini');

      setState(() => _mensagem = 'Distribuindo lotes nas quadras...');
      final quadrasComLotes = await IALotesService.processarTodasQuadras(
        quadras: _quadras,
        parametros: widget.parametros,
        escalaMPerPx: widget.escala,
        appPolylines: widget.appPolylines,
        onProgress: (atual, total) {
          if (!mounted) return;
          setState(() {
            _mensagem = 'Lotes nas quadras: $atual / $total';
          });
        },
      );

      if (!mounted) return;

      setState(() => _mensagem = 'IA: propondo lotes no mapa (Gemini + imagem)...');
      final bytes = await widget.imagemTerreno.readAsBytes();
      final ubytes = Uint8List.fromList(bytes);
      final layout = await GeminiLotesLayoutService.proporLotesNaImagem(
        imagemOriginalBytes: ubytes,
        perimetroImagemPx: widget.perimetro,
        appPolylines: widget.appPolylines,
        parametros: widget.parametros,
        escalaMPerPx: widget.escala,
      );

      var lotesTerreno = layout.lotes;
      if (lotesTerreno.isEmpty) {
        developer.log(
          'Layout Gemini vazio (${layout.erro}); usando grade no perimetro.',
          name: 'Processamento',
        );
        lotesTerreno = IALotesService.gerarLotesDentroPerimetro(
          perimetro: widget.perimetro,
          parametros: widget.parametros,
          escalaMPerPx: widget.escala,
          appPolylines: widget.appPolylines,
        );
      }

      Uint8List? previewPng;
      ui.Image? decoded;
      try {
        decoded = await decodeImageFromList(ubytes);
        if (lotesTerreno.isNotEmpty) {
          previewPng = await LoteamentoPreviewService.gerarPng(
            imagem: decoded,
            perimetro: widget.perimetro,
            lotes: lotesTerreno,
            appPolylines: widget.appPolylines,
          );
        }
      } catch (e, st) {
        developer.log('Preview PNG falhou', error: e, stackTrace: st);
      } finally {
        decoded?.dispose();
      }

      if (!mounted) return;

      final geminiOk = _analiseGemini?['sucesso'] == true;
      final layoutOk = layout.viaGemini && layout.lotes.isNotEmpty;
      setState(() {
        _mensagem = (geminiOk || layoutOk)
            ? 'Pronto! Abrindo resultado...'
            : 'Pronto (parte da IA pode ter falhado por cota). Abrindo resultado...';
      });
      await Future<void>.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultadoQuadrasScreen(
            quadras: quadrasComLotes,
            parametros: widget.parametros,
            analiseGemini: _analiseGemini,
            lotesTerreno: lotesTerreno,
            previewPngBytes: previewPng,
            layoutGeminiOk: layout.viaGemini,
          ),
        ),
      );
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _mensagem = 'Erro: $e';
      });
      developer.log('Erro no processamento', error: e, stackTrace: st);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Processando com IA')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(_mensagem, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
