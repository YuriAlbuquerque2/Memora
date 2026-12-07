import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'gerenciar_categorias.dart';
import 'categorias_service.dart';
import 'categoria_icone.dart';
import 'registros_categoria.dart';

class TodasCategorias extends StatefulWidget {
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;

  const TodasCategorias({
    super.key,
    required this.temaSelecionado,
    required this.aoMudarTema,
  });

  @override
  State<TodasCategorias> createState() => _TodasCategoriasState();
}

class _TodasCategoriasState extends State<TodasCategorias> {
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

  
  Widget construirCategoria(Map<String, dynamic> categoria) {
    final corTexto = Theme.of(context).textTheme.bodyLarge?.color;

    return SizedBox(
      height: 60,
      child: OutlinedButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RegistrosCategoria(
                categoria: categoria,
                temaSelecionado: widget.temaSelecionado,
                aoMudarTema: widget.aoMudarTema,
              ),
            ),
          );

          await carregarCategorias();
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: corTexto,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CategoriaIcone.obter(categoria['icon']?.toString()),
              size: 24,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                categoria['name'].toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                ),
              ),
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
        title: const Text('Categorias'),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Mais opções',
            onSelected: (valor) {
              if (valor == 'gerenciar') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GerenciarCategorias(
                      temaSelecionado: widget.temaSelecionado,
                      aoMudarTema: widget.aoMudarTema,
                    ),
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: 'gerenciar',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined),
                    SizedBox(width: 10),
                    Text('Gerenciar categorias'),
                  ],
                ),
              ),
            ],
          ),
        ],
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
              padding: const EdgeInsets.fromLTRB(15, 10, 15, 15),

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
                          Text(
                            erro!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17),
                          ),

                          const SizedBox(height: 12),

                          OutlinedButton(
                            onPressed: carregarCategorias,
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (categorias.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nenhuma categoria encontrada.',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return GridView.builder(
                    itemCount: categorias.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 60,
                    ),
                    itemBuilder: (context, index) {
                      return construirCategoria(categorias[index]);
                    },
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
