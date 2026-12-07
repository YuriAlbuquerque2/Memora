import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:memora/screens/registro/registro.dart';
import 'package:memora/screens/categorias/categoria_icone.dart';

class RegistrosCategoria extends StatefulWidget {
  final Map<String, dynamic> categoria;
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;

  const RegistrosCategoria({
    super.key,
    required this.categoria,
    required this.temaSelecionado,
    required this.aoMudarTema,
  });

  @override
  State<RegistrosCategoria> createState() => _RegistrosCategoriaState();
}

class _RegistrosCategoriaState extends State<RegistrosCategoria> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> memorias = [];

  bool carregando = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    carregarMemorias();
  }

  Future<void> carregarMemorias() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      setState(() {
        erro = 'Usuário não autenticado.';
        carregando = false;
      });
      return;
    }

    setState(() {
      carregando = true;
      erro = null;
    });

    try {
      final resultado = await supabase
          .from('memories')
          .select('id, content, updated_at, category_id')
          .eq('user_id', user.id)
          .eq('category_id', widget.categoria['id'])
          .order('updated_at', ascending: false);

      if (!mounted) return;

      setState(() {
        memorias = List<Map<String, dynamic>>.from(resultado);
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        erro = 'Não foi possível carregar os registros.';
      });

      debugPrint('Erro ao carregar memórias da categoria: $e');
    } finally {
      if (mounted) {
        setState(() {
          carregando = false;
        });
      }
    }
  }

  String formatarData(String data) {
    final dataConvertida = DateTime.parse(data).toLocal();

    return '${dataConvertida.day.toString().padLeft(2, '0')}/'
        '${dataConvertida.month.toString().padLeft(2, '0')}/'
        '${dataConvertida.year}';
  }

  Future<void> abrirMemoria(String memoryId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TelaRegistro(
          temaSelecionado: widget.temaSelecionado,
          aoMudarTema: widget.aoMudarTema,
          memoryId: memoryId,
        ),
      ),
    );

    await carregarMemorias();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode =
        Theme.of(context).brightness == Brightness.dark;

    final nomeCategoria =
        widget.categoria['name']?.toString() ?? 'Categoria';

    final iconeCategoria =
        CategoriaIcone.obter(widget.categoria['icon']?.toString());

    final corTexto =
        Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(nomeCategoria),
        centerTitle: true,
        foregroundColor: corTexto,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: corTexto,
            height: 1,
          ),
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
              padding: const EdgeInsets.only(
                top: 65,
                left: 15,
                right: 15,
                bottom: 15,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        iconeCategoria,
                        size: 28,
                        color: corTexto,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          nomeCategoria,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: corTexto,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Expanded(
                    child: carregando
                        ? const Center(
                            child: CircularProgressIndicator(),
                          )
                        : erro != null
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      erro!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: corTexto,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton(
                                      onPressed: carregarMemorias,
                                      child: const Text('Tentar novamente'),
                                    ),
                                  ],
                                ),
                              )
                            : memorias.isEmpty
                                ? Center(
                                    child: Text(
                                      'Nenhum registro criado para essa categoria',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 20,
                                        color: corTexto,
                                      ),
                                    ),
                                  )
                                : RefreshIndicator(
                                    onRefresh: carregarMemorias,
                                    child: ListView.builder(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      itemCount: memorias.length,
                                      itemBuilder: (context, index) {
                                        final memoria = memorias[index];

                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: SizedBox(
                                            width: double.infinity,
                                            height: 70,
                                            child: OutlinedButton(
                                              onPressed: () {
                                                abrirMemoria(
                                                  memoria['id'].toString(),
                                                );
                                              },
                                              style: OutlinedButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 6,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    memoria['content']
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontSize: 20,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    'Atualizado em: ${formatarData(memoria['updated_at'].toString())}',
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
