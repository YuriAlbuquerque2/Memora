import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'categorias_service.dart';
import 'categoria_icone.dart';
import 'categoria_formulario.dart';

class GerenciarCategorias extends StatefulWidget {
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;

  const GerenciarCategorias({
    super.key,
    required this.temaSelecionado,
    required this.aoMudarTema,
  });

  @override
  State<GerenciarCategorias> createState() => _GerenciarCategoriasState();
}

class _GerenciarCategoriasState extends State<GerenciarCategorias> {
  final CategoriasService _service = CategoriasService();

  List<Map<String, dynamic>> categorias = [];
  bool carregando = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    carregarCategorias();
  }

  Future<void> carregarCategorias() async {
    setState(() {
      carregando = true;
      erro = null;
    });

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;

      if (userId == null) {
        throw Exception('Usuário não autenticado.');
      }

      final resultado = await _service.listarCategorias(userId);

      if (!mounted) return;

      setState(() {
        categorias = resultado;
        carregando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erro = 'Não foi possível carregar as categorias.';
        carregando = false;
      });
    }
  }

  Future<void> abrirFormulario({
    Map<String, dynamic>? categoria,
  }) async {
    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => CategoriaFormulario(
          categoria: categoria,
          temaSelecionado: widget.temaSelecionado,
          aoMudarTema: widget.aoMudarTema,
        ),
      ),
    );

    if (resultado == true) {
      await carregarCategorias();
    }
  }

  Future<void> confirmarExclusao(
    Map<String, dynamic> categoria,
  ) async {
    final nome = categoria['name'].toString();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir categoria'),
        content: Text(
          'Deseja realmente excluir a categoria "$nome"? '
          'Essa ação não poderá ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await _service.excluirCategoria(
        categoria['id'].toString(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Categoria excluída com sucesso.'),
        ),
      );

      await carregarCategorias();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StateError
                ? e.message.toString()
                : 'Não foi possível excluir a categoria.',
          ),
        ),
      );
    }
  }

  Widget construirCategoria(Map<String, dynamic> categoria) {
    final nome = categoria['name'].toString();
    final isGeral = nome.toLowerCase() == 'geral';

    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 5,
        ),
        child: Row(
          children: [
            Icon(
              CategoriaIcone.obter(categoria['icon']?.toString()),
              size: 25,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    style: const TextStyle(fontSize: 17),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (categoria['description'] != null &&
                      categoria['description'].toString().trim().isNotEmpty)
                    Text(
                      categoria['description'].toString().trim(),
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),

            IconButton(
              tooltip: 'Editar categoria',
              onPressed: () => abrirFormulario(
                categoria: categoria,
              ),
              icon: const Icon(Icons.edit_outlined),
            ),

            IconButton(
              tooltip: 'Excluir categoria',
              onPressed: isGeral
                  ? null
                  : () => confirmarExclusao(categoria),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode =
        Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: const Text('Gerenciar categorias'),
      ),

      floatingActionButton: OutlinedButton(
        onPressed: () => abrirFormulario(),
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
          side: BorderSide(
            color: Theme.of(context).textTheme.bodyLarge!.color!,
          ),
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          fixedSize: const Size(56, 56),
          shape: const CircleBorder(),
        ),
        child: const Icon(
          Icons.add,
          size: 30,
        ),
      ),

      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              isDarkMode
                  ? 'imagens/Fundo_escuro.png'
                  : 'imagens/Fundo_claro.png',
              fit: BoxFit.cover,
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(15),

              child: Builder(
                builder: (context) {
                  if (carregando) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (erro != null) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(erro!),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: carregarCategorias,
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: carregarCategorias,
                    child: ListView(
                      padding: const EdgeInsets.only(
                        bottom: 80,
                      ),
                      children: [
                        ...categorias.map(construirCategoria),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
