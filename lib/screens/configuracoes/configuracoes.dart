import 'package:flutter/material.dart';
import 'package:memora/screens/categorias/gerenciar_categorias.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Configuracoes extends StatefulWidget {
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;

  const Configuracoes({
    super.key,
    required this.temaSelecionado,
    required this.aoMudarTema,
  });

  @override
  State<Configuracoes> createState() => _ConfiguracoesState();
}

class _ConfiguracoesState extends State<Configuracoes> {
  bool _classificacaoAutomatica = true;
  bool _confirmarAntesSalvar = false;
  bool _sugerirCampos = true;
  bool _carregandoPreferencias = true;

  @override
  void initState() {
    super.initState();
    _carregarPreferencias();
  }

  Future<void> _carregarPreferencias() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _classificacaoAutomatica = p.getBool('ia_classificacao_automatica') ?? true;
      _confirmarAntesSalvar = p.getBool('ia_confirmar_antes_salvar') ?? false;
      _sugerirCampos = p.getBool('ia_sugerir_campos') ?? true;
      _carregandoPreferencias = false;
    });
  }

  Future<void> _salvarPreferencia(String chave, bool valor) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(chave, valor);
  }

  Widget construirDivisor() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Divider(
        height: 1,
        thickness: 1,
        indent: 0,
        endIndent: 0,
        color: Theme.of(context).textTheme.bodyLarge?.color,
      ),
    );
  }

  Widget construirTitulo(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        titulo,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).textTheme.bodyLarge?.color,
        ),
      ),
    );
  }

  Widget construirOpcaoIndisponivel(String titulo) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              titulo,
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          Switch(
            value: false,
            onChanged: null,
          ),
        ],
      ),
    );
  }

  Widget construirConteudo(Widget filho) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: filho,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode =
        Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Configurações'),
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Theme.of(context).textTheme.bodyLarge?.color,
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
            child: ListView(
              padding: const EdgeInsets.symmetric(
                vertical: 15,
              ),
              children: [

                // APARÊNCIA
                construirConteudo(
                  construirTitulo('Aparência'),
                ),

                construirConteudo(
                  Text(
                    'Tema',
                    style: TextStyle(
                      fontSize: 15,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                construirConteudo(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<ThemeMode>(
                        value: widget.temaSelecionado,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(
                            value: ThemeMode.system,
                            child: Text('Padrão do dispositivo'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.light,
                            child: Text('Claro'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.dark,
                            child: Text('Escuro'),
                          ),
                        ],
                        onChanged: (novoTema) {
                          if (novoTema == null) return;

                          widget.aoMudarTema(novoTema);
                        },
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                construirDivisor(),

                // INTELIGÊNCIA
                construirConteudo(
                  construirTitulo('Inteligência'),
                ),

                if (_carregandoPreferencias)
                  const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
                else ...[
                  construirConteudo(SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Classificação automática'),
                    subtitle: const Text('Identificar categoria e tipo ao escrever um registro.'),
                    value: _classificacaoAutomatica,
                    onChanged: (v) { setState(() => _classificacaoAutomatica = v); _salvarPreferencia('ia_classificacao_automatica', v); },
                  )),
                  construirConteudo(SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Confirmar antes de salvar'),
                    subtitle: const Text('Exibir uma confirmação antes de gravar o registro.'),
                    value: _confirmarAntesSalvar,
                    onChanged: (v) { setState(() => _confirmarAntesSalvar = v); _salvarPreferencia('ia_confirmar_antes_salvar', v); },
                  )),
                  construirConteudo(SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sugerir campos faltantes'),
                    subtitle: const Text('Preencher automaticamente os campos com informações identificadas.'),
                    value: _sugerirCampos,
                    onChanged: (v) { setState(() => _sugerirCampos = v); _salvarPreferencia('ia_sugerir_campos', v); },
                  )),
                ],

                const SizedBox(height: 10),

                construirDivisor(),

                // ORGANIZAÇÃO
                construirConteudo(
                  construirTitulo('Organização'),
                ),

                construirConteudo(
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => GerenciarCategorias(
                            temaSelecionado: widget.temaSelecionado,
                            aoMudarTema: widget.aoMudarTema,
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          Theme.of(context).textTheme.bodyLarge?.color,
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Gerenciar categorias'),
                        Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                construirDivisor(),

                // DADOS
                construirConteudo(
                  construirTitulo('Dados'),
                ),

                construirConteudo(
                  OutlinedButton(
                    onPressed: null,
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Exportar registros (em breve)'),
                  ),
                ),

                const SizedBox(height: 10),

                construirDivisor(),

                // PRIVACIDADE
                construirConteudo(
                  construirTitulo('Privacidade'),
                ),

                construirConteudo(
                  construirOpcaoIndisponivel(
                    'Bloqueio por biometria',
                  ),
                ),

                const SizedBox(height: 10),

                construirDivisor(),

                // SOBRE
                construirConteudo(
                  construirTitulo('Sobre o Memora'),
                ),
                
                construirConteudo(
                  Text(
                    'Versão 1.0.0',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
