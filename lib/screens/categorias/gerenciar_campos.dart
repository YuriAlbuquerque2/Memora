import 'package:flutter/material.dart';
import 'categorias_service.dart';

class GerenciarCampos extends StatefulWidget {
  final Map<String, dynamic> tipo;

  const GerenciarCampos({
    super.key,
    required this.tipo,
  });

  @override
  State<GerenciarCampos> createState() => _GerenciarCamposState();
}

class _GerenciarCamposState extends State<GerenciarCampos> {
  final CategoriasService _service = CategoriasService();

  List<Map<String, dynamic>> _campos = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    carregarCampos();
  }

  Future<void> carregarCampos() async {
    setState(() => _carregando = true);

    try {
      final resultado = await _service.listarCampos(
        widget.tipo['id'].toString(),
      );

      if (!mounted) return;

      setState(() {
        _campos = resultado;
      });
    } catch (e) {
      if (mounted) {
        mostrarMensagem('Erro ao carregar os campos: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _carregando = false);
      }
    }
  }

  Future<void> abrirFormulario({
    Map<String, dynamic>? campo,
  }) async {
    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return _FormularioCampo(campo: campo);
      },
    );

    if (!mounted || resultado == null) return;

    try {
      if (campo == null) {
        await _service.criarCampo(
          tipoId: widget.tipo['id'].toString(),
          nome: resultado['name'],
          tipoDado: resultado['field_type'],
          obrigatorio: resultado['required'],
        );

        mostrarMensagem('Campo adicionado com sucesso.');
      } else {
        await _service.atualizarCampo(
          campoId: campo['id'].toString(),
          nome: resultado['name'],
          tipoDado: resultado['field_type'],
          obrigatorio: resultado['required'],
        );

        mostrarMensagem('Campo atualizado com sucesso.');
      }

      await carregarCampos();
    } catch (e) {
      if (mounted) {
        mostrarMensagem('Não foi possível salvar o campo: $e');
      }
    }
  }

  Future<void> excluirCampo(Map<String, dynamic> campo) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir campo'),
          content: Text(
            'Deseja realmente excluir o campo '
            '"${campo['name']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar != true || !mounted) return;

    try {
      await _service.excluirCampo(campo['id'].toString());

      await carregarCampos();

      if (mounted) {
        mostrarMensagem('Campo excluído com sucesso.');
      }
    } catch (e) {
      if (mounted) {
        mostrarMensagem('Não foi possível excluir o campo: $e');
      }
    }
  }

  void mostrarMensagem(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  String nomeTipoDado(String? tipo) {
    switch (tipo) {
      case 'text':
        return 'Texto';
      case 'numeric':
        return 'Número';
      case 'date':
        return 'Data';
      case 'time':
        return 'Horário';
      case 'datetime':
        return 'Data e hora';
      default:
        return tipo ?? 'Não definido';
    }
  }

  IconData iconeTipoDado(String? tipo) {
    switch (tipo) {
      case 'numeric':
        return Icons.numbers;
      case 'date':
        return Icons.calendar_today;
      case 'time':
        return Icons.access_time;
      case 'datetime':
        return Icons.event;
      default:
        return Icons.text_fields;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Campos: ${widget.tipo['name']}'),
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : _campos.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nenhum campo cadastrado neste tipo.\n'
                      'Adicione campos para organizar as informações.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: carregarCampos,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _campos.length,
                    itemBuilder: (context, index) {
                      final campo = _campos[index];
                      final obrigatorio = campo['required'] == true;

                      return Card(
                        child: ListTile(
                          leading: Icon(
                            iconeTipoDado(
                              campo['field_type']?.toString(),
                            ),
                          ),
                          title: Text(campo['name'].toString()),
                          subtitle: Text(
                            '${nomeTipoDado(campo['field_type']?.toString())}'
                            '${obrigatorio ? ' • Obrigatório' : ' • Opcional'}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (valor) {
                              if (valor == 'editar') {
                                abrirFormulario(campo: campo);
                              } else if (valor == 'excluir') {
                                excluirCampo(campo);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'editar',
                                child: Text('Editar'),
                              ),
                              PopupMenuItem(
                                value: 'excluir',
                                child: Text('Excluir'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: OutlinedButton(
        onPressed: () => abrirFormulario(),
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          fixedSize: const Size(56, 56),
          shape: const CircleBorder(),
        ),
        child: const Icon(Icons.add, size: 30),
      ),
    );
  }
}

class _FormularioCampo extends StatefulWidget {
  final Map<String, dynamic>? campo;

  const _FormularioCampo({
    this.campo,
  });

  @override
  State<_FormularioCampo> createState() => _FormularioCampoState();
}

class _FormularioCampoState extends State<_FormularioCampo> {
  final TextEditingController _nomeController = TextEditingController();

  String _tipoDado = 'text';
  bool _obrigatorio = false;

  @override
  void initState() {
    super.initState();

    if (widget.campo != null) {
      _nomeController.text = widget.campo!['name'].toString();
      _tipoDado = widget.campo!['field_type'].toString();
      _obrigatorio = widget.campo!['required'] == true;
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  void salvar() {
    final nome = _nomeController.text.trim();

    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o nome do campo.'),
        ),
      );
      return;
    }

    Navigator.pop(context, {
      'name': nome,
      'field_type': _tipoDado,
      'required': _obrigatorio,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.campo == null ? 'Novo campo' : 'Editar campo',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nomeController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome do campo',
                hintText: 'Ex.: Diretor, Ano, Gênero...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              value: _tipoDado,
              decoration: const InputDecoration(
                labelText: 'Tipo de dado',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'text',
                  child: Text('Texto'),
                ),
                DropdownMenuItem(
                  value: 'numeric',
                  child: Text('Número'),
                ),
                DropdownMenuItem(
                  value: 'date',
                  child: Text('Data'),
                ),
                DropdownMenuItem(
                  value: 'time',
                  child: Text('Horário'),
                ),
                DropdownMenuItem(
                  value: 'datetime',
                  child: Text('Data e hora'),
                ),
              ],
              onChanged: (valor) {
                if (valor != null) {
                  setState(() => _tipoDado = valor);
                }
              },
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Campo obrigatório'),
              value: _obrigatorio,
              onChanged: (valor) {
                setState(() => _obrigatorio = valor ?? false);
              },
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: salvar,
          child: Text(
            widget.campo == null ? 'Adicionar' : 'Salvar',
          ),
        ),
      ],
    );
  }
}
