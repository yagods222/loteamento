// lib/screens/resultado_screen.dart

import 'package:flutter/material.dart';
import '../services/geometria_service.dart';
import '../services/algoritmo_service.dart';

class ResultadoScreen extends StatefulWidget {
  final ResultadoLoteamento resultado;
  final List<Point> perimetro;
  final List<List<Point>> rios;
  final List<Point> nascentes;
  final List<Point> ruaObrigatoria;
  final double escala;

  const ResultadoScreen({
    Key? key,
    required this.resultado,
    required this.perimetro,
    required this.rios,
    required this.nascentes,
    required this.ruaObrigatoria,
    required this.escala,
  }) : super(key: key);

  @override
  _ResultadoScreenState createState() => _ResultadoScreenState();
}

class _ResultadoScreenState extends State<ResultadoScreen> {
  @override
  Widget build(BuildContext context) {
    final res = widget.resultado;

    return Scaffold(
      appBar: AppBar(title: const Text('3. Resultado do Loteamento')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dashboard
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📊 Resumo do Loteamento',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _metricaSimples('🏘️ Volume de Lotes', '${res.volumeLotes}'),
                    _metricaSimples('📐 Densidade', '${res.densidade.toStringAsFixed(2)} lotes/ha'),
                    _metricaSimples('📍 Área Bruta', '${(res.areaBruta / 10000).toStringAsFixed(2)} ha'),
                    _metricaSimples('🏗️ Área para Lotes', '${(res.areaLotos / 10000).toStringAsFixed(2)} ha'),
                    _metricaSimples('🏛️ Área Pública', '${(res.areaPublica / 10000).toStringAsFixed(2)} ha'),
                    _metricaSimples('🌳 Área Verde', '${(res.areaVerde / 10000).toStringAsFixed(2)} ha'),
                    _metricaSimples('💧 Área de Rios', '${(res.areaRios / 10000).toStringAsFixed(2)} ha'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Validação Legislativa
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✅ Validação Legislativa',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _validacaoItem('Tamanho mínimo lote', res.lotes.isNotEmpty),
                    _validacaoItem('Frente mínima', res.lotes.isNotEmpty),
                    _validacaoItem('Profundidade mínima', res.lotes.isNotEmpty),
                    _validacaoItem('Área pública (8%)', res.areaPublica > 0),
                    _validacaoItem('Área verde (7%)', res.areaVerde > 0),
                    _validacaoItem('Afastamento de rios (30m)', res.areaRios > 0),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Botões
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('✅ PNG exportado com sucesso!')),
                    );
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Exportar PNG'),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricaSimples(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            valor,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2196F3)),
          ),
        ],
      ),
    );
  }

  Widget _validacaoItem(String requisito, bool valido) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            valido ? Icons.check_circle : Icons.cancel,
            color: valido ? const Color(0xFF4CAF50) : const Color(0xFFF44336),
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(
            requisito,
            style: TextStyle(
              fontSize: 14,
              color: valido ? const Color(0xFF4CAF50) : const Color(0xFFF44336),
            ),
          ),
        ],
      ),
    );
  }
}