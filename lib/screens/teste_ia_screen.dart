import 'package:flutter/material.dart';
import '../services/ia_service.dart';

class TesteIaScreen extends StatefulWidget {
  const TesteIaScreen({super.key});

  @override
  State<TesteIaScreen> createState() => _TesteIaScreenState();
}

class _TesteIaScreenState extends State<TesteIaScreen> {
  final IaService _iaService = IaService();
  final TextEditingController _mensagemController =
      TextEditingController();

  bool _modeloExiste = false;
  bool _baixando = false;
  bool _carregando = false;
  bool _gerando = false;

  double _progressoDownload = 0;
  double _progressoCarregamento = 0;

  String _status = 'Verificando modelo...';
  String _resposta = '';

  bool get _ocupado => _baixando || _carregando || _gerando;

  @override
  void initState() {
    super.initState();
    _verificarModelo();
  }

  Future<void> _verificarModelo() async {
    try {
      final existe = await _iaService.modeloExiste();

      if (!mounted) return;

      setState(() {
        _modeloExiste = existe;
        _status = existe
            ? 'Modelo encontrado. Pronto para carregar.'
            : 'Modelo ainda não foi baixado.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro ao verificar modelo: $e';
      });
    }
  }

  Future<void> _baixarModelo() async {
    setState(() {
      _baixando = true;
      _progressoDownload = 0;
      _status = 'Baixando modelo...';
      _resposta = '';
    });

    try {
      await _iaService.baixarModelo(
        onProgress: (progresso) {
          if (!mounted) return;

          setState(() {
            _progressoDownload = progresso;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _modeloExiste = true;
        _status = 'Download concluído!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro no download: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _baixando = false;
        });
      }
    }
  }

  Future<void> _carregarModelo() async {
    setState(() {
      _carregando = true;
      _progressoCarregamento = 0;
      _status = 'Carregando modelo na memória...';
      _resposta = '';
    });

    try {
      await _iaService.carregarModelo(
        onProgress: (progresso) {
          if (!mounted) return;

          setState(() {
            _progressoCarregamento = progresso;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _status = 'Modelo carregado! IA pronta para conversar.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro ao carregar modelo: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  Future<void> _gerarResposta() async {
    final mensagem = _mensagemController.text.trim();

    if (mensagem.isEmpty) {
      setState(() {
        _status = 'Digite uma mensagem primeiro.';
      });
      return;
    }

    setState(() {
      _gerando = true;
      _resposta = '';
      _status = 'A IA está gerando uma resposta...';
    });

    try {
      final resposta = await _iaService.gerarResposta(mensagem);

      if (!mounted) return;

      setState(() {
        _resposta = resposta;
        _status = 'Resposta gerada com sucesso!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Erro durante a geração: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _gerando = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _mensagemController.dispose();
    _iaService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modeloCarregado = _iaService.modeloCarregado;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teste da IA local'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.smart_toy_outlined,
                size: 64,
              ),
              const SizedBox(height: 12),

              const Text(
                'Memora - Teste de IA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(_status),

              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: _ocupado || _modeloExiste
                    ? null
                    : _baixarModelo,
                icon: const Icon(Icons.download),
                label: const Text('1. Baixar modelo'),
              ),

              if (_baixando) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _progressoDownload,
                ),
                const SizedBox(height: 6),
                Text(
                  '${(_progressoDownload * 100).toStringAsFixed(1)}%',
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: _ocupado || !_modeloExiste || modeloCarregado
                    ? null
                    : _carregarModelo,
                icon: const Icon(Icons.memory),
                label: const Text('2. Carregar modelo'),
              ),

              if (_carregando) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _progressoCarregamento > 0
                      ? _progressoCarregamento
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  _progressoCarregamento > 0
                      ? '${(_progressoCarregamento * 100).toStringAsFixed(1)}%'
                      : 'Inicializando...',
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 12),

              if (modeloCarregado)
                const Text(
                  'Modelo carregado e pronto para uso.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              const Divider(height: 36),

              const Text(
                '3. Testar a IA',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _mensagemController,
                enabled: modeloCarregado && !_ocupado,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Digite uma mensagem para a IA...',
                ),
              ),

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: modeloCarregado && !_ocupado
                    ? _gerarResposta
                    : null,
                icon: const Icon(Icons.send),
                label: const Text('Enviar mensagem'),
              ),

              if (_gerando) ...[
                const SizedBox(height: 16),
                const Center(
                  child: CircularProgressIndicator(),
                ),
              ],

              if (_resposta.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Resposta da IA:',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(_resposta),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
