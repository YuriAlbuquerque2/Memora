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

  String _iconeSelecionado = 'geral';
  bool _salvando = false;
  bool _carregandoTipos = false;

  List<Map<String, dynamic>> _tipos = [];

  bool get _estaEditando => widget.categoria != null;

  bool get _ehGeral =>
      widget.categoria?['name']?.toString().toLowerCase() == 'geral';

  final Map<String, String> _icones = {
    'geral': 'Lista',
    'saude': 'Hospital',
    'carrinho_de_compras': 'Carrinho de compras',
    'livro': 'Livro',
    'lampada': 'Lâmpada',
    'dinheiro': 'Dinheiro',
    'casa': 'Casa',
    'maleta': 'Maleta',
    'veiculo': 'Caminhão',
    'aviao': 'Avião',
    'prato': 'Prato',
    'televisao': 'TV',
  };

  @override
  void initState() {
    super.initState();

    if (_estaEditando) {
      _nomeController.text = widget.categoria!['name'].toString();
      _iconeSelecionado =
          widget.categoria!['icon']?.toString() ?? 'geral';

      carregarTipos();
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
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
        );
      } else {
        final userId = Supabase.instance.client.auth.currentUser!.id;

        await _service.criarCategoria(
          userId: userId,
          nome: nome,
          icone: _iconeSelecionado,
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

  
  Future<String?> abrirDialogoTipo({
    String? nomeInicial,
    required String titulo,
    required String textoBotao,
  }) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return _DialogoTipo(
          titulo: titulo,
          textoBotao: textoBotao,
          nomeInicial: nomeInicial,
        );
      },
    );
  }

  Future<void> adicionarTipo() async {
    final nome = await abrirDialogoTipo(
      titulo: 'Novo tipo',
      textoBotao: 'Adicionar',
    );

    if (!mounted || nome == null || nome.trim().isEmpty) return;

    try {
      await _service.criarTipo(
        categoriaId: widget.categoria!['id'].toString(),
        nome: nome.trim(),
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
    final nome = await abrirDialogoTipo(
      nomeInicial: tipo['name'].toString(),
      titulo: 'Editar tipo',
      textoBotao: 'Salvar',
    );

    if (!mounted || nome == null || nome.trim().isEmpty) return;

    try {
      await _service.atualizarTipo(
        tipoId: tipo['id'].toString(),
        nome: nome.trim(),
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
                      subtitle: const Text('Toque para gerenciar os campos'),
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

  const _DialogoTipo({
    required this.titulo,
    required this.textoBotao,
    this.nomeInicial,
  });

  @override
  State<_DialogoTipo> createState() => _DialogoTipoState();
}

class _DialogoTipoState extends State<_DialogoTipo> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(
      text: widget.nomeInicial ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Nome do tipo',
          hintText: 'Ex.: Livro, Curso, Prova...',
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
            Navigator.of(context).pop(
              _controller.text.trim(),
            );
          },
          child: Text(widget.textoBotao),
        ),
      ],
    );
  }
}

