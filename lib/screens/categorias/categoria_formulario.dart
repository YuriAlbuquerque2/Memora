import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'categorias_service.dart';
import 'categoria_icone.dart';
import 'gerenciar_campos.dart';

class CategoriaFormulario extends StatefulWidget {
  final Map<String, dynamic>? categoria;
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;

  const CategoriaFormulario({
    super.key,
    this.categoria,
    required this.temaSelecionado,
    required this.aoMudarTema,
  });

  @override
  State<CategoriaFormulario> createState() => _CategoriaFormularioState();
}

class _CategoriaFormularioState extends State<CategoriaFormulario> {
  final CategoriasService _service = CategoriasService();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();

  String _iconeSelecionado = 'geral';
  bool _salvando = false;
  bool _carregandoTipos = false;

  List<Map<String, dynamic>> _tipos = [];

  bool get _estaEditando => widget.categoria != null;

  bool get _ehGeral =>
      widget.categoria?['name']?.toString().toLowerCase() == 'geral';

  final Map<String, String> _icones = CategoriaIcone.nomes;

  @override
  void initState() {
    super.initState();

    if (_estaEditando) {
      _nomeController.text = widget.categoria!['name'].toString();
      _descricaoController.text =
          widget.categoria!['description']?.toString() ?? '';
      _iconeSelecionado =
          widget.categoria!['icon']?.toString() ?? 'geral';

      carregarTipos();
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> salvarCategoria() async {
    final nome = _nomeController.text.trim();

    if (nome.isEmpty) {
      mostrarMensagem('Informe o nome da categoria.');
      return;
    }

    setState(() => _salvando = true);

    try {
      if (_estaEditando) {
        await _service.atualizarCategoria(
          categoriaId: widget.categoria!['id'].toString(),
          nome: nome,
          icone: _iconeSelecionado,
          descricao: _descricaoController.text.trim().isEmpty
              ? null
              : _descricaoController.text.trim(),
        );
      } else {
        final userId = Supabase.instance.client.auth.currentUser!.id;

        await _service.criarCategoria(
          userId: userId,
          nome: nome,
          icone: _iconeSelecionado,
          descricao: _descricaoController.text.trim().isEmpty
              ? null
              : _descricaoController.text.trim(),
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      mostrarMensagem('Não foi possível salvar a categoria: $e');
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  Future<void> carregarTipos() async {
    if (!_estaEditando) return;

    setState(() => _carregandoTipos = true);

    try {
      final resultado = await _service.listarTipos(
        widget.categoria!['id'].toString(),
      );

      if (!mounted) return;

      setState(() {
        _tipos = resultado;
      });
    } catch (e) {
      mostrarMensagem('Erro ao carregar os tipos: $e');
    } finally {
      if (mounted) {
        setState(() => _carregandoTipos = false);
      }
    }
  }

  
  Future<Map<String, String>?> abrirDialogoTipo({
    String? nomeInicial,
    String? descricaoInicial,
    required String titulo,
    required String textoBotao,
  }) {
    return showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return _DialogoTipo(
          titulo: titulo,
          textoBotao: textoBotao,
          nomeInicial: nomeInicial,
          descricaoInicial: descricaoInicial,
        );
      },
    );
  }

  Future<void> adicionarTipo() async {
    final dados = await abrirDialogoTipo(
      titulo: 'Novo tipo',
      textoBotao: 'Adicionar',
    );

    if (!mounted || dados == null || dados['name']!.trim().isEmpty) return;

    try {
      await _service.criarTipo(
        categoriaId: widget.categoria!['id'].toString(),
        nome: dados['name']!.trim(),
        descricao: dados['description']!.trim().isEmpty
            ? null
            : dados['description']!.trim(),
      );

      await carregarTipos();

      if (mounted) {
        mostrarMensagem('Tipo adicionado com sucesso.');
      }
    } catch (e) {
      if (mounted) {
        mostrarMensagem('Não foi possível adicionar o tipo: $e');
      }
    }
  }

  Future<void> editarTipo(Map<String, dynamic> tipo) async {
    final dados = await abrirDialogoTipo(
      nomeInicial: tipo['name'].toString(),
      descricaoInicial: tipo['description']?.toString() ?? '',
      titulo: 'Editar tipo',
      textoBotao: 'Salvar',
    );

    if (!mounted || dados == null || dados['name']!.trim().isEmpty) return;

    try {
      await _service.atualizarTipo(
        tipoId: tipo['id'].toString(),
        nome: dados['name']!.trim(),
        descricao: dados['description']!.trim().isEmpty
            ? null
            : dados['description']!.trim(),
      );

      await carregarTipos();

      if (mounted) {
        mostrarMensagem('Tipo atualizado com sucesso.');
      }
    } catch (e) {
      if (mounted) {
        mostrarMensagem('Não foi possível atualizar o tipo: $e');
      }
    }
  }


  Future<void> excluirTipo(Map<String, dynamic> tipo) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir tipo'),
          content: Text(
            'Deseja realmente excluir o tipo '
            '"${tipo['name']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) return;

    try {
      await _service.excluirTipo(tipo['id'].toString());

      await carregarTipos();

      if (mounted) {
        mostrarMensagem('Tipo excluído com sucesso.');
      }
    } catch (e) {
      mostrarMensagem('Não foi possível excluir o tipo: $e');
    }
  }

  void mostrarMensagem(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _estaEditando ? 'Editar categoria' : 'Nova categoria',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nomeController,
              enabled: !_ehGeral,
              decoration: const InputDecoration(
                labelText: 'Nome da categoria',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: _descricaoController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descrição da categoria (opcional)',
                hintText: 'Explique quais informações pertencem a esta categoria.',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),

            if (_ehGeral)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'A categoria Geral é reservada pelo sistema '
                  'e não pode ter seu nome alterado.',
                  style: TextStyle(fontSize: 12),
                ),
              ),

            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              value: _iconeSelecionado,
              decoration: const InputDecoration(
                labelText: 'Ícone',
                border: OutlineInputBorder(),
              ),
              items: _icones.entries.map((entrada) {
                return DropdownMenuItem<String>(
                  value: entrada.key,
                  child: Row(
                    children: [
                      Icon(CategoriaIcone.obter(entrada.key)),
                      const SizedBox(width: 10),
                      Text(entrada.value),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (valor) {
                if (valor != null) {
                  setState(() {
                    _iconeSelecionado = valor;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _salvando ? null : salvarCategoria,
                child: _salvando
                    ? const CircularProgressIndicator()
                    : const Text('Salvar categoria'),
              ),
            ),

            if (_estaEditando) ...[
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tipos de informação',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: adicionarTipo,
                    icon: const Icon(Icons.add),
                    tooltip: 'Adicionar tipo',
                  ),
                ],
              ),

              const Text(
                'Os tipos organizam as diferentes informações '
                'que podem ser armazenadas nesta categoria.',
              ),

              const SizedBox(height: 12),

              if (_carregandoTipos)
                const Center(
                  child: CircularProgressIndicator(),
                )
              else if (_tipos.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Nenhum tipo cadastrado nesta categoria.',
                    ),
                  ),
                )
              else
                ..._tipos.map((tipo) {
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.label_outline),
                      title: Text(tipo['name'].toString()),
                      subtitle: Text(
                        (tipo['description']?.toString().trim().isNotEmpty ?? false)
                            ? tipo['description'].toString()
                            : 'Toque para gerenciar os campos',
                      ),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => GerenciarCampos(tipo: tipo),
                          ),
                        );
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => editarTipo(tipo),
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: 'Editar tipo',
                          ),
                          IconButton(
                            onPressed: () => excluirTipo(tipo),
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Excluir tipo',
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}


class _DialogoTipo extends StatefulWidget {
  final String titulo;
  final String textoBotao;
  final String? nomeInicial;
  final String? descricaoInicial;

  const _DialogoTipo({
    required this.titulo,
    required this.textoBotao,
    this.nomeInicial,
    this.descricaoInicial,
  });

  @override
  State<_DialogoTipo> createState() => _DialogoTipoState();
}

class _DialogoTipoState extends State<_DialogoTipo> {
  late final TextEditingController _controller;
  late final TextEditingController _descricaoController;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(
      text: widget.nomeInicial ?? '',
    );
    _descricaoController = TextEditingController(
      text: widget.descricaoInicial ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nome do tipo',
                hintText: 'Ex.: Livro, Curso, Prova...',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descricaoController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descrição do tipo (opcional)',
                hintText: 'Explique que tipo de informação será armazenada.',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop({
              'name': _controller.text.trim(),
              'description': _descricaoController.text.trim(),
            });
          },
          child: Text(widget.textoBotao),
        ),
      ],
    );
  }
}

