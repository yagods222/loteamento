// lib/screens/parametros_cidade_screen.dart

import 'package:flutter/material.dart';
import '../models/parametros_model.dart';
import '../utils/constants.dart';
import 'calibration_screen.dart';

class ParametrosCidadeScreen extends StatefulWidget {
  const ParametrosCidadeScreen({super.key});

  @override
  State<ParametrosCidadeScreen> createState() => _ParametrosCidadeScreenState();
}

class _ParametrosCidadeScreenState extends State<ParametrosCidadeScreen> {
  late TextEditingController _tamMinimoLoteController;
  late TextEditingController _frenteMinimaController;
  late TextEditingController _profundidadeMinimaController;
  late TextEditingController _larguraRuaController;
  late TextEditingController _afastamentoRioController;
  late TextEditingController _raioNascenteController;
  late TextEditingController _percentualAreaPublicaController;
  late TextEditingController _percentualAreaVerdeController;

  late ParametrosCidade _parametros;
  String _presetSelecionado = 'palhoca';

  @override
  void initState() {
    super.initState();
    _parametros = ParametrosCidade.padraoPalhoca();
    _inicializarControladores();
  }

  void _inicializarControladores() {
    _tamMinimoLoteController = TextEditingController(
      text: _parametros.tamanhoMinimoLote.toStringAsFixed(0),
    );
    _frenteMinimaController = TextEditingController(
      text: _parametros.frenteMinima.toStringAsFixed(1),
    );
    _profundidadeMinimaController = TextEditingController(
      text: _parametros.profundidadeMinima.toStringAsFixed(1),
    );
    _larguraRuaController = TextEditingController(
      text: _parametros.larguraRua.toStringAsFixed(1),
    );
    _afastamentoRioController = TextEditingController(
      text: _parametros.afastamentoRio.toStringAsFixed(1),
    );
    _raioNascenteController = TextEditingController(
      text: _parametros.raioNascente.toStringAsFixed(1),
    );
    _percentualAreaPublicaController = TextEditingController(
      text: (_parametros.percentualAreaPublica * 100).toStringAsFixed(1),
    );
    _percentualAreaVerdeController = TextEditingController(
      text: (_parametros.percentualAreaVerde * 100).toStringAsFixed(1),
    );
  }

  void _carregarPreset(String preset) {
    setState(() {
      _presetSelecionado = preset;
      _parametros = _obterPreset(preset);
      _inicializarControladores();
    });
  }

  ParametrosCidade _obterPreset(String preset) {
    switch (preset) {
      case 'brasil':
        return ParametrosCidade.padraoGenericoBrasil();
      case 'premium':
        return ParametrosCidade.premiumResidencial();
      default:
        return ParametrosCidade.padraoPalhoca();
    }
  }

  @override
  void dispose() {
    _tamMinimoLoteController.dispose();
    _frenteMinimaController.dispose();
    _profundidadeMinimaController.dispose();
    _larguraRuaController.dispose();
    _afastamentoRioController.dispose();
    _raioNascenteController.dispose();
    _percentualAreaPublicaController.dispose();
    _percentualAreaVerdeController.dispose();
    super.dispose();
  }

  void _validarEProxima() {
    try {
      final tamLote = double.parse(_tamMinimoLoteController.text);
      final frente = double.parse(_frenteMinimaController.text);
      final profundidade = double.parse(_profundidadeMinimaController.text);
      final larguraRua = double.parse(_larguraRuaController.text);
      final afastamentoRio = double.parse(_afastamentoRioController.text);
      final raioNascente = double.parse(_raioNascenteController.text);
      final areaPublica = double.parse(_percentualAreaPublicaController.text) / 100;
      final areaVerde = double.parse(_percentualAreaVerdeController.text) / 100;

      // Validações
      if (tamLote < Constants.tamanhoMinimoLoteMinimo ||
          tamLote > Constants.tamanhoMinimoLoteMaximo) {
        _mostrarErro('Tamanho lote deve estar entre ${Constants.tamanhoMinimoLoteMinimo} e ${Constants.tamanhoMinimoLoteMaximo} m²');
        return;
      }

      if (frente < Constants.frenteMinimaMinima ||
          frente > Constants.frenteMinimaMaxima) {
        _mostrarErro('Frente deve estar entre ${Constants.frenteMinimaMinima} e ${Constants.frenteMinimaMaxima} m');
        return;
      }

      if (profundidade < Constants.profundidadeMinimaMinima ||
          profundidade > Constants.profundidadeMinimaMaxima) {
        _mostrarErro('Profundidade deve estar entre ${Constants.profundidadeMinimaMinima} e ${Constants.profundidadeMinimaMaxima} m');
        return;
      }

      if ((areaPublica + areaVerde) > Constants.percentualMaximoAreas) {
        _mostrarErro('Soma de áreas pública+verde não pode exceder 50%');
        return;
      }

      final parametrosAtualizados = ParametrosCidade(
        tamanhoMinimoLote: tamLote,
        frenteMinima: frente,
        profundidadeMinima: profundidade,
        larguraRua: larguraRua,
        afastamentoRio: afastamentoRio,
        raioNascente: raioNascente,
        percentualAreaPublica: areaPublica,
        percentualAreaVerde: areaVerde,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CalibrationScreen(
            parametros: parametrosAtualizados,
          ),
        ),
      );
    } catch (e) {
      _mostrarErro('Erro: Verifique se todos os campos estão preenchidos corretamente');
    }
  }

  void _mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: const Color(0xFFF44336),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('0. Parâmetros da Cidade'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Presets rápidos
            const Text(
              'Presets Rápidos',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: Constants.presetsNomes.entries.map((entry) {
                final isSelected = _presetSelecionado == entry.key;
                return FilterChip(
                  label: Text(entry.value),
                  selected: isSelected,
                  onSelected: (_) => _carregarPreset(entry.key),
                  backgroundColor: const Color(0xFFE3F2FD),
                  selectedColor: const Color(0xFFBBDEFB),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Seção: Dimensões dos Lotes
            _construirSecao(
              titulo: '📐 Dimensões Mínimas dos Lotes',
              campos: [
                _construirCampo(
                  label: 'Tamanho Mínimo do Lote (m²)',
                  controller: _tamMinimoLoteController,
                  hint: '200',
                ),
                _construirCampo(
                  label: 'Frente Mínima (m)',
                  controller: _frenteMinimaController,
                  hint: '10',
                ),
                _construirCampo(
                  label: 'Profundidade Mínima (m)',
                  controller: _profundidadeMinimaController,
                  hint: '20',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Seção: Infraestrutura
            _construirSecao(
              titulo: '🛣️ Infraestrutura',
              campos: [
                _construirCampo(
                  label: 'Largura da Rua (rua + calçada, m)',
                  controller: _larguraRuaController,
                  hint: '14',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Seção: Áreas de Proteção
            _construirSecao(
              titulo: '💧 Áreas de Proteção',
              campos: [
                _construirCampo(
                  label: 'Afastamento do Rio (m)',
                  controller: _afastamentoRioController,
                  hint: '30',
                ),
                _construirCampo(
                  label: 'Raio de Proteção da Nascente (m)',
                  controller: _raioNascenteController,
                  hint: '50',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Seção: Áreas Obrigatórias
            _construirSecao(
              titulo: '🏛️ Áreas Obrigatórias (% da área)',
              campos: [
                _construirCampo(
                  label: 'Percentual Área Pública (%)',
                  controller: _percentualAreaPublicaController,
                  hint: '8',
                  sufixo: '%',
                ),
                _construirCampo(
                  label: 'Percentual Área Verde (%)',
                  controller: _percentualAreaVerdeController,
                  hint: '7',
                  sufixo: '%',
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Botão Próximo
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _validarEProxima,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Próximo: Calibração de Escala →',
                  style: TextStyle(fontSize: 16, color: Color(0xFFFFFFFF), fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _construirSecao({
    required String titulo,
    required List<Widget> campos,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2FD),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBBDEFB)),
          ),
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D47A1),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...campos,
      ],
    );
  }

  Widget _construirCampo({
    required String label,
    required TextEditingController controller,
    required String hint,
    String? sufixo,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixText: sufixo,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }
}