import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:memora/screens/configuracoes/configuracoes.dart';
import 'package:memora/screens/registro/registro.dart';

class TodosRegistros extends StatefulWidget {
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;

  const TodosRegistros({
    super.key,
    required this.temaSelecionado,
    required this.aoMudarTema,
  });

  @override
  State<TodosRegistros> createState() => _TodosRegistros();
}

class _TodosRegistros extends State<TodosRegistros> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> memorias = [];
  bool isSearchClicked = false;
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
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
        carregando = false;
        memorias = [];
      });
      return;
    }

    try {
      final registros = await supabase
          .from('memories')
          .select('''
            id,
            content,
            updated_at,
            category_id,
            categories (
              name,
              icon
            )
          ''')
          .eq('user_id', user.id)
          .order('updated_at', ascending: false);

      if (!mounted) return;

      setState(() {
        memorias = List<Map<String, dynamic>>.from(registros);
        carregando = false;
        erro = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        carregando = false;
        erro = 'Não foi possível carregar seus registros.';
      });

      debugPrint('Erro ao carregar registros: $e');
    }
  }

  IconData getCategoryIcon(String? icon) {
    switch (icon) {
      case 'saude':
        return Icons.local_hospital;

      case 'carrinho_de_compras':
        return Icons.shopping_cart;

      case 'livro':
        return Icons.book;

      case 'lampada':
        return Icons.lightbulb;

      case 'dinheiro':
        return Icons.money;

      case 'casa':
        return Icons.house;

      case 'maleta':
        return Icons.work;

      case 'veiculo':
        return Icons.fire_truck;

      case 'aviao':
        return Icons.airplanemode_active;

      case 'prato':
        return Icons.restaurant;

      case 'televisao':
        return Icons.tv;

      case 'geral':
        return Icons.list;

      default:
        return Icons.folder;
    }
  }

  String formatarData(String data) {
    final dataConvertida = DateTime.parse(data).toLocal();

    return '${dataConvertida.day.toString().padLeft(2, '0')}/'
        '${dataConvertida.month.toString().padLeft(2, '0')}/'
        '${dataConvertida.year}';
  }

  Future<void> abrirRegistro(String memoryId) async {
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

  Future<void> adicionarRegistro() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TelaRegistro(
          temaSelecionado: widget.temaSelecionado,
          aoMudarTema: widget.aoMudarTema,
        ),
      ),
    );

    await carregarMemorias();
  }

  Widget construirListaRegistros() {
    if (carregando) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (erro != null) {
      return Center(
        child: Text(
          erro!,
          style: TextStyle(
            fontSize: 18,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (memorias.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 30),
          child: Text(
            'Ainda não há registros.\nComece guardando alguma coisa.',
            style: TextStyle(
              fontSize: 20,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      children: memorias.map((memoria) {
        final categoria = memoria['categories'];

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            height: 70,
            child: OutlinedButton(
              onPressed: () {
                abrirRegistro(memoria['id'].toString());
              },

              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(
                        getCategoryIcon(categoria?['icon']?.toString()),
                        size: 25,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          memoria['content']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 20,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  Text(
                    '${categoria?['name'] ?? 'Sem categoria'} · '
                    '${formatarData(memoria['updated_at'].toString())}',
                    style: const TextStyle(
                      fontSize: 20,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode =
        Theme.of(context).brightness == Brightness.dark;

    final corTexto =
        Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: isSearchClicked
            ? Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value){
                    setState((){

                      searchQuery = value;
                    }

                    );
                  },
                  decoration: InputDecoration(
                    hintText: 'Pesquisar...',
                    hintStyle: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                )
            )
            : const Text('Memora'),
              centerTitle: true,
              titleTextStyle: TextStyle(
                fontSize: 20,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              actions: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      isSearchClicked = !isSearchClicked;
                      if (!isSearchClicked) {
                        _searchController.clear();
                      
                      }
                    });
                  },
                  icon: Icon(
                    isSearchClicked ? Icons.close : Icons.search,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                    size: 30,
                  ),
                ),

                IconButton(
                  onPressed: () {
                    Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Configuracoes(
              temaSelecionado: widget.temaSelecionado,
              aoMudarTema: widget.aoMudarTema,
            ),
          ),
        );
            },

            color: Theme.of(context).textTheme.bodyLarge?.color,

            icon: Icon(
              Icons.settings,
            ),
          ),
        ],

        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Theme.of(context).textTheme.bodyLarge?.color,
            height: 1.0,
          ),
        ),
      ),

      body: Stack(
        children: [

          // Imagem de fundo.
          Positioned.fill(
            child: Image.asset(
              isDarkMode
                  ? 'imagens/Fundo_escuro.png'
                  : 'imagens/Fundo_claro.png',
              fit: BoxFit.cover,
            ),
          ),

          // Conteúdo rolável.
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(
                top: 125,
                bottom: 140,
              ),

              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    if (memorias.isNotEmpty)
                      Text(
                        'Seus registros',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: corTexto,
                        ),
                      ),

                    const SizedBox(height: 15),

                    construirListaRegistros(),

                  ],
                ),
              ),
            ),
          ),

          // Elementos fixos na parte inferior.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,

            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                ),

                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    Align(
                      alignment: Alignment.centerRight,

                      child: OutlinedButton(
                        onPressed: adicionarRegistro,

                        style: OutlinedButton.styleFrom(
                          iconColor: corTexto,
                          iconSize: 50,
                          shape: const CircleBorder(),
                        ),

                        child: const Icon(Icons.add),
                      ),
                    ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [

                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                          },

                          style: TextButton.styleFrom(
                            foregroundColor: corTexto,
                            iconSize: 25,
                          ),

                          icon: const Icon(Icons.home),

                          label: const Text(
                            'Início',
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        Text(
                          '|',
                          style: TextStyle(
                            fontSize: 25,
                            color: corTexto,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(width: 5),

                        const Icon(
                          Icons.assignment,
                          size: 25,
                          color: Colors.blue,
                        ),

                        const SizedBox(width: 5),

                        const Text(
                          'Registros',
                          style: TextStyle(
                            fontSize: 25,
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
