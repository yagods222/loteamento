import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/parametros_model.dart';
import '../models/quadra_model.dart';
import '../services/mapa_png_export_service.dart';

class ResultadoQuadrasScreen extends StatefulWidget {
  final List<Quadra> quadras;
  final ParametrosCidade parametros;
  final Map<String, dynamic>? analiseGemini;
  /// Lotes no espaco da imagem (poligonos em pixels da foto).
  final List<LoteGerado>? lotesTerreno;
  final Uint8List? previewPngBytes;
  final bool layoutGeminiOk;

  const ResultadoQuadrasScreen({
    super.key,
    required this.quadras,
    required this.parametros,
    this.analiseGemini,
    this.lotesTerreno,
    this.previewPngBytes,
    this.layoutGeminiOk = false,
  });

  @override
  State<ResultadoQuadrasScreen> createState() => _ResultadoQuadrasScreenState();
}

class _ResultadoQuadrasScreenState extends State<ResultadoQuadrasScreen> {
  bool _salvandoMapa = false;

  Future<void> _salvarMapaPng() async {
    final bytes = widget.previewPngBytes;
    if (bytes == null) return;
    setState(() => _salvandoMapa = true);
    try {
      final path = await MapaPngExportService.salvarPng(bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mapa salvo em:\n$path'),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nao foi possivel salvar o PNG: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _salvandoMapa = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalLotesQuadras = widget.quadras.fold<int>(0, (sum, q) => sum + (q.lotes?.length ?? 0));
    final lotesMapa = widget.lotesTerreno?.length ?? 0;
    final totalLotes = lotesMapa > 0 ? lotesMapa : totalLotesQuadras;

    final lotesViaveis = widget.analiseGemini?['lotes_viaves'] ?? totalLotes;
    final densidadeOtima = (widget.analiseGemini?['densidade_otima'] ?? 0).toDouble();
    final padrao = widget.analiseGemini?['padrao_ruas_sugerido'] ?? 'Não analisado';
    final recomendacoes = (widget.analiseGemini?['recomendacoes'] as List?)?.cast<String>() ?? [];
    final geminiFalhou = widget.analiseGemini != null && widget.analiseGemini!['sucesso'] != true;
    final erroGemini = widget.analiseGemini?['erro']?.toString();

    return Scaffold(
      appBar: AppBar(title: const Text('Resultado: Loteamento Otimizado com IA'), elevation: 0),
      body: Column(
        children: [
          if (geminiFalhou)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  border: Border.all(color: Colors.deepOrange.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.deepOrange.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Analise IA indisponivel',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              erroGemini != null && erroGemini.length > 320
                                  ? '${erroGemini.substring(0, 320)}...'
                                  : (erroGemini ??
                                      'Cota, rede ou resposta invalida. Veja ai.google.dev/gemini-api/docs/rate-limits.'),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📊 Resumo Executivo',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _metricaCard('Lotes Viáveis', '$lotesViaveis', const Color(0xFF2196F3)),
                        _metricaCard('Densidade Ótima', '${densidadeOtima.toStringAsFixed(1)} /ha', const Color(0xFF4CAF50)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _metricaCard('Padrão Ruas', padrao, const Color(0xFFFFC107)),
                        _metricaCard('Quadras', '${widget.quadras.length}', const Color(0xFF9C27B0)),
                      ],
                    ),
                    if (lotesMapa > 0) ...[
                      const SizedBox(height: 12),
                      Text(
                        widget.layoutGeminiOk
                            ? 'Lotes no mapa: sugestao visual da Gemini ($lotesMapa poligonos).'
                            : 'Lotes no mapa: grade automatica no perimetro ($lotesMapa poligonos).',
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                    if (recomendacoes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          border: Border.all(color: Colors.blue),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('💡 Recomendações da IA',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blue)),
                            const SizedBox(height: 8),
                            ...recomendacoes.map((rec) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text('• $rec', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                            )),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.previewPngBytes != null) ...[
                    const Text('Mapa com lotes sobre sua imagem',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 380,
                      width: double.infinity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade400),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: InteractiveViewer(
                            minScale: 0.2,
                            maxScale: 8,
                            child: Image.memory(
                              widget.previewPngBytes!,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  const Text('Quadras Geradas',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...widget.quadras.asMap().entries.map((entry) {
                    final index = entry.key;
                    final quadra = entry.value;
                    return _construirCardQuadra(quadra, index + 1);
                  }),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (widget.previewPngBytes != null)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _salvandoMapa ? null : _salvarMapaPng,
                      icon: _salvandoMapa
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.save_alt),
                      label: Text(_salvandoMapa ? 'Salvando...' : 'Salvar mapa PNG'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Mapa PNG indisponivel nesta execucao'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricaCard(String label, String valor, Color cor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: 0.1),
          border: Border.all(color: cor, width: 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: cor, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text(valor, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: cor)),
          ],
        ),
      ),
    );
  }

  Widget _construirCardQuadra(Quadra quadra, int numero) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quadra $numero', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Lotes: ${quadra.lotesEsperados}'),
                Text('Área: ${(quadra.areaQuadra / 10000).toStringAsFixed(2)} ha'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}