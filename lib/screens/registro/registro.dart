import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:memora/functions/categorias_automaticas.dart';
import 'widgets/campos_personalizados.dart';
import 'widgets/selecao_categoria.dart';
import 'widgets/selecao_tipo.dart';
import 'widgets/campo_memoria.dart';
import 'widgets/menu_registro.dart';
import 'registro_service.dart';
import 'package:memora/services/notificacao_service.dart';
import 'package:memora/services/ia_service.dart';
import 'package:memora/services/embedding_service.dart';
import 'package:memora/services/classificador_service.dart';
import 'package:memora/models/sugestao_ia.dart';
import 'package:memora/screens/categorias/categorias_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TelaRegistro extends StatefulWidget {
  final ThemeMode temaSelecionado;
  final Function(ThemeMode) aoMudarTema;
  final String? memoryId;

  const TelaRegistro({super.key, required this.temaSelecionado, required this.aoMudarTema, this.memoryId});

  @override
  State<TelaRegistro> createState() => _TelaRegistro();
}

class _TelaRegistro extends State<TelaRegistro> {

  final FocusNode _focusNode = FocusNode();
  final TextEditingController contentController = TextEditingController();
  final Map<String, TextEditingController> fieldControllers = {};
  final supabase = Supabase.instance.client;
  final registroService = RegistroService(Supabase.instance.client);
  List<Map<String, dynamic>> categorias = [];
  String? categoriaSelecionada;
  List<Map<String, dynamic>> tipos = [];
  String? tipoSelecionado;
  List<Map<String, dynamic>> campos = [];
  DateTime? dataCriacao;
  List<Map<String, dynamic>> lembretes = [];
  bool carregandoLembretes = false;
  final IaService _iaService = IaService();
  final CategoriasService _categoriasService = CategoriasService();

  // Controle da análise automática (a inferência real será conectada depois).
  Timer? _timerAnaliseIA;
  int _versaoConteudo = 0;
  bool _aguardandoAnaliseIA = false;
  bool _iaProcessando = false;
  bool _salvando = false;
  bool _classificacaoAutomatica = true;
  bool _sugerirCampos = true;
  bool _confirmarAntesSalvar = false;
  String? _mensagemIA;

  bool get _conteudoValido => contentController.text.trim().isNotEmpty;

  bool get _camposObrigatoriosValidos {
    for (final campo in campos) {
      if (campo['required'] == true) {
        final fieldId = campo['id'].toString();
        if ((fieldControllers[fieldId]?.text.trim() ?? '').isEmpty) {
          return false;
        }
      }
    }
    return true;
  }

  bool get _podeSalvar =>
      !_salvando &&
      !_aguardandoAnaliseIA &&
      !_iaProcessando &&
      _conteudoValido &&
      categoriaSelecionada != null &&
      tipoSelecionado != null &&
      _camposObrigatoriosValidos;

  String get _textoCabecalhoIA {
    if (!_classificacaoAutomatica) {
      return 'Classificação automática desativada';
    }
    if (_iaProcessando) return 'Memora analisando...';
    if (_mensagemIA != null) return _mensagemIA!;
    return 'Memora aguardando...';
  }

  void _aoAlterarConteudo(String valor) {
    if (widget.memoryId != null || !_classificacaoAutomatica) {
      setState(() {});
      return;
    }

    _timerAnaliseIA?.cancel();
    _versaoConteudo++;
    unawaited(_iaService.pararGeracao());

    if (valor.trim().isEmpty) {
      setState(() {
        _aguardandoAnaliseIA = false;
        _iaProcessando = false;
        _mensagemIA = null;
      });
      return;
    }

    setState(() {
      _aguardandoAnaliseIA = true;
      _iaProcessando = false;
      _mensagemIA = null;
    });

    final versaoAtual = _versaoConteudo;
    _timerAnaliseIA = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted || versaoAtual != _versaoConteudo) return;

      setState(() {
        _aguardandoAnaliseIA = false;
        _iaProcessando = true;
      });

      _analisarComIA(valor, versaoAtual);
    });
  }

  // Uma escolha manual invalida qualquer análise pendente ou em andamento.
  void _aoSelecionarClassificacaoManualmente() {
    _timerAnaliseIA?.cancel();
    _versaoConteudo++;
    unawaited(_iaService.pararGeracao());
    setState(() {
      _aguardandoAnaliseIA = false;
      _iaProcessando = false;
      _mensagemIA = null;
    });
  }

  Future<void> _salvarRegistro() async {
    if (!_podeSalvar) return;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sua sessão expirou. Entre novamente.')),
      );
      return;
    }

    if (_confirmarAntesSalvar) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirmar registro'),
          content: const Text('Deseja salvar este registro?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Revisar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salvar')),
          ],
        ),
      );
      if (confirmar != true || !mounted) return;
    }

    setState(() => _salvando = true);

    try {
      if (widget.memoryId == null) {
        await registroService.salvarNovoRegistro(
          userId: userId,
          categoryId: categoriaSelecionada,
          typeId: tipoSelecionado,
          content: contentController.text,
          campos: campos,
          fieldControllers: fieldControllers,
        );
      } else {
        await registroService.atualizarRegistro(
          memoryId: widget.memoryId!,
          userId: userId,
          categoryId: categoriaSelecionada,
          typeId: tipoSelecionado,
          content: contentController.text,
          campos: campos,
          fieldControllers: fieldControllers,
        );
      }

      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar o registro: $error')),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final preferencias = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _classificacaoAutomatica =
              preferencias.getBool('ia_classificacao_automatica') ?? true;
          _sugerirCampos =
              preferencias.getBool('ia_sugerir_campos') ?? true;
          _confirmarAntesSalvar =
              preferencias.getBool('ia_confirmar_antes_salvar') ?? false;
        });
      }
      carregarTodasCategorias();

      if (widget.memoryId != null) {
        await carregarRegistro(widget.memoryId!);
      } else {
        _focusNode.requestFocus();
        unawaited(_prepararIA());
      }
    });
  }

  @override
  void dispose() {
    _timerAnaliseIA?.cancel();
    _focusNode.dispose();
    contentController.dispose();

    for (final controller in fieldControllers.values) {
      controller.dispose();
    }

    unawaited(_iaService.dispose());
    
    super.dispose();
  }

  Future<void> carregarRegistro(String memoryId) async {
    final userId = supabase.auth.currentUser?.id;

    if (userId == null) return;

    final memoria = await registroService.buscarRegistro(
      memoryId,
      userId,
    );

    final valoresCampos = await registroService.buscarValoresCampos(
      memoryId,
    );

    contentController.text = memoria['content']?.toString() ?? '';

    dataCriacao = DateTime.parse(
      memoria['created_at'].toString(),
    ).toLocal();

    await carregarLembretes(memoryId);

    final categoryId = memoria['category_id']?.toString();
    final typeId = memoria['type_id']?.toString();

    if (categoryId == null) return;

    setState(() {
      categoriaSelecionada = categoryId;
    });

    await carregarTipos(categoryId);

    if (typeId == null) return;

    setState(() {
      tipoSelecionado = typeId;
    });

    await carregarCampos(typeId);

    for (final campo in valoresCampos) {
      final fieldId = campo['field_id'].toString();
      final value = campo['value'];

      if (fieldControllers.containsKey(fieldId)) {
        fieldControllers[fieldId]!.text = value?.toString() ?? '';
      }
    }

    setState(() {});
  }

  Future<void> carregarTodasCategorias() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;

    if (userId == null) return;

    final categoriasCarregadas =
        await CategoriasAutomaticas.lerTodasCategorias(userId);

    if (!mounted) return;
    
    setState(() {
      categorias = categoriasCarregadas;
    });
  }

  Future<void> carregarTipos(String categoryId) async {
    final response = await registroService.buscarTipos(categoryId);

    setState(() {
      tipos = response;
    });
  }

  
  Future<void> carregarCampos(
    String typeId, {
    int? versaoEsperada,
  }) async {
    final novosCampos = await registroService.buscarCampos(typeId);

    if (!mounted ||
        (versaoEsperada != null &&
            versaoEsperada != _versaoConteudo)) {
      return;
    }

    final novosControllers = <String, TextEditingController>{};

    for (final campo in novosCampos) {
      final fieldId = campo['id'].toString();

      novosControllers[fieldId] = TextEditingController();
    }

    for (final controller in fieldControllers.values) {
      controller.dispose();
    }

    fieldControllers
      ..clear()
      ..addAll(novosControllers);

    setState(() {
      campos = novosCampos;
    });
  }

  Future<void> selecionarData(String fieldId) async {
    final data = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (data != null) {
      fieldControllers[fieldId]?.text =
          '${data.day.toString().padLeft(2, '0')}/'
          '${data.month.toString().padLeft(2, '0')}/'
          '${data.year}';
      _aoSelecionarClassificacaoManualmente();
      if (mounted) setState(() {});
    }
  }

  Future<void> selecionarHorario(String fieldId) async {
    final horario = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (horario != null) {
      fieldControllers[fieldId]?.text =
          '${horario.hour.toString().padLeft(2, '0')}:'
          '${horario.minute.toString().padLeft(2, '0')}';
      _aoSelecionarClassificacaoManualmente();
      if (mounted) setState(() {});
    }
  }

  String formatarData(String data) {
    final dataConvertida = DateTime.parse(data).toLocal();

    return '${dataConvertida.day.toString().padLeft(2, '0')}/'
        '${dataConvertida.month.toString().padLeft(2, '0')}/'
        '${dataConvertida.year}';
  }


  // =========================
  // GERENCIAMENTO DE LEMBRETES
  // =========================

  // Gera um identificador inteiro estável a partir do UUID.
  // O mesmo lembrete sempre terá o mesmo ID de notificação.
  int gerarIdNotificacao(String uuid) {
    int hash = 0x811c9dc5;

    for (final unidade in uuid.codeUnits) {
      hash = (hash ^ unidade) * 0x01000193;
      hash = hash & 0x7fffffff;
    }

    return hash;
  }

  // Carrega os lembretes de um registro.
  Future<void> carregarLembretes(String memoryId) async {
    if (!mounted) return;

    setState(() {
      carregandoLembretes = true;
    });

    try {
      final resultado =
          await registroService.buscarLembretes(memoryId);

      if (!mounted) return;

      setState(() {
        lembretes = resultado;
        carregandoLembretes = false;
      });

      // Garante que os lembretes ativos futuros estejam agendados.
      for (final lembrete in resultado) {
        await sincronizarNotificacao(lembrete);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        carregandoLembretes = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao carregar lembretes: $e'),
        ),
      );
    }
  }

  // Agenda ou cancela a notificação conforme o estado do lembrete.
  Future<void> sincronizarNotificacao(
    Map<String, dynamic> lembrete,
  ) async {
    final id = gerarIdNotificacao(lembrete['id'].toString());

    final ativo = lembrete['active'] == true;

    final dataHora = DateTime.parse(
      lembrete['remind_at'].toString(),
    ).toLocal();

    if (ativo && dataHora.isAfter(DateTime.now())) {
      await NotificacaoService.agendar(
        id: id,
        titulo: 'Lembrete do Memora',
        descricao: contentController.text.trim().isEmpty
            ? 'Você tem um registro para revisar.'
            : contentController.text.trim().length > 100
                ? '${contentController.text.trim().substring(0, 100)}...'
                : contentController.text.trim(),
        dataHora: dataHora,
      );
    } else {
      await NotificacaoService.cancelar(id);
    }
  }

  // Abre os seletores de data e horário.
  
  Future<DateTime?> selecionarDataHora({
    DateTime? inicial,
  }) async {
    final agora = DateTime.now();

    DateTime dataInicial = inicial ?? agora;

    if (dataInicial.isBefore(agora)) {
      dataInicial = agora;
    }

    final data = await showDatePicker(
      context: context,
      initialDate: dataInicial,
      firstDate: DateTime(agora.year, agora.month, agora.day),
      lastDate: DateTime(2100),
    );

    if (data == null || !mounted) return null;

    final mesmoDia =
        data.year == agora.year &&
        data.month == agora.month &&
        data.day == agora.day;

    final horarioInicial = mesmoDia
        ? TimeOfDay.fromDateTime(agora)
        : inicial != null &&
                data.year == inicial.year &&
                data.month == inicial.month &&
                data.day == inicial.day
            ? TimeOfDay.fromDateTime(inicial)
            : const TimeOfDay(hour: 9, minute: 0);

    final horario = await showTimePicker(
      context: context,
      initialTime: horarioInicial,
    );

    if (horario == null) return null;

    final resultado = DateTime(
      data.year,
      data.month,
      data.day,
      horario.hour,
      horario.minute,
    );

    if (!resultado.isAfter(DateTime.now())) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escolha uma data e horário futuros.'),
        ),
      );

      return null;
    }

    return resultado;
  }


  // Cria um lembrete.
  Future<void> adicionarLembrete() async {
    final memoryId = widget.memoryId;

    if (memoryId == null) return;

    final dataHora = await selecionarDataHora();

    if (dataHora == null || !mounted) return;

    if (!dataHora.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escolha uma data e horário futuros.'),
        ),
      );
      return;
    }

    try {
      final novoLembrete =
          await registroService.criarLembrete(
        memoryId: memoryId,
        dataHora: dataHora,
      );

      await sincronizarNotificacao(novoLembrete);

      await carregarLembretes(memoryId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lembrete criado com sucesso!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao criar lembrete: $e'),
        ),
      );
    }
  }

  // Edita a data e o horário de um lembrete.
  Future<void> editarLembrete(
    Map<String, dynamic> lembrete,
  ) async {
    final dataAtual = DateTime.parse(
      lembrete['remind_at'].toString(),
    ).toLocal();

    final novaData = await selecionarDataHora(
      inicial: dataAtual,
    );

    if (novaData == null || !mounted) return;

    if (!novaData.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escolha uma data e horário futuros.'),
        ),
      );
      return;
    }

    try {
      await registroService.atualizarLembrete(
        reminderId: lembrete['id'].toString(),
        dataHora: novaData,
        ativo: lembrete['active'] == true,
      );

      final atualizado = {
        ...lembrete,
        'remind_at': novaData.toUtc().toIso8601String(),
      };

      await sincronizarNotificacao(atualizado);

      await carregarLembretes(widget.memoryId!);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lembrete atualizado!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao editar lembrete: $e'),
        ),
      );
    }
  }

  // Ativa ou desativa um lembrete.
  Future<void> alterarStatusLembrete(
    Map<String, dynamic> lembrete,
    bool ativo,
  ) async {
    final id = lembrete['id'].toString();

    final dataHora = DateTime.parse(
      lembrete['remind_at'].toString(),
    ).toLocal();

    if (ativo && !dataHora.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este lembrete já passou. Edite a data primeiro.'),
        ),
      );
      return;
    }

    try {
      await registroService.atualizarLembrete(
        reminderId: id,
        dataHora: dataHora,
        ativo: ativo,
      );

      final atualizado = {
        ...lembrete,
        'active': ativo,
      };

      await sincronizarNotificacao(atualizado);

      await carregarLembretes(widget.memoryId!);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao alterar lembrete: $e'),
        ),
      );
    }
  }

  // Exclui um lembrete.
  Future<void> excluirLembrete(
    Map<String, dynamic> lembrete,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir lembrete'),
        content: const Text(
          'Deseja realmente excluir este lembrete?',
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

    if (confirmar != true || !mounted) return;

    try {
      final id = lembrete['id'].toString();

      // Primeiro cancela a notificação no Android.
      await NotificacaoService.cancelar(
        gerarIdNotificacao(id),
      );

      // Depois exclui o registro no Supabase.
      await registroService.excluirLembrete(id);

      await carregarLembretes(widget.memoryId!);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lembrete excluído!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao excluir lembrete: $e'),
        ),
      );
    }
  }

  // Formata data e horário para exibição.
  String formatarDataHora(String valor) {
    final data = DateTime.parse(valor).toLocal();

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year;

    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$ano às $hora:$minuto';
  }


  Future<void> confirmarExclusao() async {
  final confirmar = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(
          'Excluir registro',
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        content: Text(
          'Tem certeza que deseja excluir este registro?',
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            child: const Text('Excluir'),
          ),
        ],
      );
    },
  );

  if (confirmar == true) {
    await excluirRegistro();
  }
}

  
  Future<void> excluirRegistro() async {
    final userId = supabase.auth.currentUser?.id;

    if (userId == null || widget.memoryId == null) return;

    try {
      // Busca os lembretes associados à memória.
      final lembretesDoRegistro =
          await registroService.buscarLembretes(widget.memoryId!);

      // Cancela todas as notificações locais.
      for (final lembrete in lembretesDoRegistro) {
        await NotificacaoService.cancelar(
          gerarIdNotificacao(lembrete['id'].toString()),
        );
      }

      // Exclui a memória e seus dados relacionados.
      await registroService.excluirRegistro(
        memoryId: widget.memoryId!,
        userId: userId,
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error, stackTrace) {
      print('ERRO AO EXCLUIR: $error');
      print('STACK TRACE: $stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao excluir registro: $error'),
        ),
      );
    }
  }

  bool lembreteVencido(Map<String, dynamic> lembrete) {
    final dataHora = DateTime.parse(
      lembrete['remind_at'].toString(),
    ).toLocal();

    return !dataHora.isAfter(DateTime.now());
  }



  Widget construirSecaoLembretes() {
    final corTexto = Theme.of(context).textTheme.bodyLarge?.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Lembretes cadastrados',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: corTexto,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        if (carregandoLembretes)
          const Center(
            child: CircularProgressIndicator(),
          )

        else if (lembretes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Nenhum lembrete criado para este registro.',
              style: TextStyle(
                color: corTexto,
                fontSize: 14,
              ),
            ),
          )

        else
          ...lembretes.map((lembrete) {
            final vencido = lembreteVencido(lembrete);
            final ativo = lembrete['active'] == true;

            return Card(
              color: Theme.of(context).colorScheme.surface,
              child: ListTile(
                leading: Icon(
                  vencido
                      ? Icons.notifications_off
                      : ativo
                          ? Icons.notifications_active
                          : Icons.notifications_off,
                  color: vencido ? Colors.grey : corTexto,
                ),

                title: Text(
                  formatarDataHora(
                    lembrete['remind_at'].toString(),
                  ),
                  style: TextStyle(
                    color: vencido ? Colors.grey : corTexto,
                    fontWeight: FontWeight.w600,
                    decoration: vencido
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),

                subtitle: Text(
                  vencido
                      ? 'Vencido'
                      : ativo
                          ? 'Ativo'
                          : 'Desativado',
                  style: TextStyle(
                    color: vencido ? Colors.grey : corTexto,
                  ),
                ),

                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: ativo,
                      onChanged: vencido
                          ? null
                          : (valor) {
                              alterarStatusLembrete(
                                lembrete,
                                valor,
                              );
                            },
                    ),

                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert,
                        color: corTexto,
                      ),
                      onSelected: (opcao) {
                        if (opcao == 'editar' && !vencido) {
                          editarLembrete(lembrete);
                        } else if (opcao == 'excluir') {
                          excluirLembrete(lembrete);
                        }
                      },
                      itemBuilder: (context) => [
                        if (!vencido)
                          const PopupMenuItem(
                            value: 'editar',
                            child: Text('Editar'),
                          ),
                        const PopupMenuItem(
                          value: 'excluir',
                          child: Text('Excluir'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  String _normalizarNome(String? nome) {
    return (nome ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  Map<String, dynamic>? _buscarPorNome(
    List<Map<String, dynamic>> lista,
    String? nome,
  ) {
    if (nome == null || nome.trim().isEmpty) {
      return null;
    }

    final nomeProcurado = _normalizarNome(nome);

    for (final item in lista) {
      if (_normalizarNome(item['name']?.toString()) == nomeProcurado) {
        return item;
      }
    }

    return null;
  }

  List<Map<String, dynamic>>? _estruturaIA;

  // Baixa os arquivos antecipadamente, sem manter os dois modelos na RAM.
  // Os modelos são carregados sob demanda, durante a etapa que os utiliza.
  Future<void> _prepararIA() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        _estruturaIA = await _categoriasService.listarEstruturaCompleta(userId);
      }

      final embeddings = EmbeddingService();
      if (!await embeddings.modeloExiste()) {
        await embeddings.baixarModelo();
      }

      if (!await _iaService.modeloExiste()) {
        await _iaService.baixarModelo();
      }
    } catch (erro) {
      debugPrint('Erro ao preparar a IA: $erro');
    }
  }

  // Embeddings escolhem categoria e tipo; sem o modelo, usa a IA generativa.
  // O Qwen é descarregado antes dos embeddings e vice-versa.
  Future<SugestaoIA> _classificar(
    String texto,
    List<Map<String, dynamic>> estrutura,
  ) async {
    final embeddings = EmbeddingService();

    // Evita que o Qwen e o EmbeddingGemma permaneçam carregados juntos.
    await _iaService.descarregarModelo();

    try {
      if (!await embeddings.modeloExiste()) await embeddings.baixarModelo();
      if (await embeddings.modeloExiste()) {
        await embeddings.carregar();
        final resultado = await ClassificadorService().classificar(
          conteudo: texto,
          estrutura: estrutura,
        );
        debugPrint('Classificação: ${resultado.ranking.map((r) => '${r.key}='
            '${r.value.toStringAsFixed(3)}').join(' | ')}');
        return resultado.sugestao;
      }
    } catch (erro) {
      debugPrint('Embeddings indisponíveis, usando a IA generativa: $erro');
    } finally {
      // Libera o modelo nativo mesmo se a classificação falhar.
      await embeddings.descarregar();
    }

    if (!await _iaService.modeloExiste()) await _iaService.baixarModelo();
    await _iaService.carregarModelo();
    return _iaService.classificarMemoria(conteudo: texto, estrutura: estrutura);
  }

  Future<void> _analisarComIA(String texto, int versao) async {
    bool desatualizada() =>
        !mounted ||
        versao != _versaoConteudo ||
        texto != contentController.text;

    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Usuário não autenticado.');

      final estrutura = _estruturaIA ??
          await _categoriasService.listarEstruturaCompleta(userId);
      _estruturaIA = estrutura;
      if (desatualizada()) return;

      final sugestao = await _classificar(texto, estrutura);
      if (desatualizada()) return;

      final categoria = _buscarPorNome(estrutura, sugestao.categoria) ??
          _buscarPorNome(estrutura, 'Geral');
      if (categoria == null) throw Exception('Categoria não identificada.');

      final tiposCategoria = (categoria['types'] as List?)
              ?.map((tipo) => Map<String, dynamic>.from(tipo as Map))
              .toList() ??
          [];
      final tipo = _buscarPorNome(tiposCategoria, sugestao.tipo);

      // Mostra a classificação antes de extrair os campos.
      setState(() {
        categoriaSelecionada = categoria['id'].toString();
        tipoSelecionado = tipo?['id'].toString();
        tipos = tiposCategoria;
        campos = [];
      });

      if (tipo == null && tiposCategoria.isNotEmpty) {
        throw Exception('Tipo não identificado.');
      }

      if (tipo != null) {
        await carregarCampos(tipoSelecionado!, versaoEsperada: versao);
        if (desatualizada()) return;

        if (_sugerirCampos) {
          await _iaService.carregarModelo();
          if (desatualizada()) return;

          final valores = await _iaService.extrairCampos(
          conteudo: texto,
          categoriaNome: categoria['name'].toString(),
          tipoNome: tipo['name'].toString(),
            campos: campos,
          );
          if (desatualizada()) return;

          for (final campo in campos) {
            final valor = valores[campo['name'].toString()];
            if (valor != null) {
              fieldControllers[campo['id'].toString()]?.text = valor;
            }
          }
        }
      }

      setState(() {
        _iaProcessando = false;
        _mensagemIA = 'Memora identificou:';
      });
    } catch (erro) {
      if (!mounted || versao != _versaoConteudo) return;

      setState(() {
        _iaProcessando = false;
        _mensagemIA = 'Memora não conseguiu identificar o assunto';
      });
      debugPrint('Erro na classificação da IA: $erro');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final userId = supabase.auth.currentUser?.id;

    return Scaffold(
      extendBodyBehindAppBar: true, 

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          widget.memoryId == null
          ? 'Novo registro'
          : 'Editar registro',
        ),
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
          MenuRegistro(
            permiteExcluir: widget.memoryId != null,
            aoExcluir: confirmarExclusao,
            aoAdicionarLembrete: adicionarLembrete,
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
          Positioned.fill(
            child: Image.asset( 
              isDarkMode ? 'imagens/Fundo_escuro.png' : 'imagens/Fundo_claro.png',
              fit: BoxFit.cover,
            ),
          ),

          Positioned.fill(
            child: Column(
              children: [

                SizedBox(
                  height: kToolbarHeight + MediaQuery.of(context).padding.top,
                ),

                CampoMemoria(
                  controller: contentController,
                  focusNode: _focusNode,
                  onChanged: _aoAlterarConteudo,
                ),

                Divider(
                  height: 1,
                  thickness: 1,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),

                // SizedBox(height: 15),

                Expanded(
                    child: ListView(
                      padding: EdgeInsets.only(bottom: 90),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            top: 16,
                            bottom: 50,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.memoryId == null) ...[
                                Text(
                                  _textoCabecalhoIA,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: _iaProcessando
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).textTheme.bodyLarge?.color,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],

                              if (widget.memoryId != null && dataCriacao != null) ...[
                                Text(
                                  'Data de criação: ${formatarData(dataCriacao!.toIso8601String())}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Theme.of(context).textTheme.bodyLarge?.color,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],

                              SizedBox(height: 15),

                              SelecaoCategoria(
                                categorias: categorias,
                                categoriaSelecionada: categoriaSelecionada,

                                aoAlterar: (valor) async {
                                  if (valor == null) return;

                                  _aoSelecionarClassificacaoManualmente();
                                  setState(() {
                                    categoriaSelecionada = valor;
                                    tipoSelecionado = null;
                                    tipos = [];
                                    campos = [];
                                  });

                                  await carregarTipos(valor);
                                },
                              ),

                              SizedBox(height: 15),

                              if (categoriaSelecionada != null)
                                SelecaoTipo(
                                  tipos: tipos,
                                  tipoSelecionado: tipoSelecionado,
                                  aoAlterar: (valor) async {
                                    if (valor == null) return;

                                    _aoSelecionarClassificacaoManualmente();
                                    setState(() {
                                      tipoSelecionado = valor;
                                      campos = [];
                                    });

                                    await carregarCampos(valor);
                                  },
                                ),

                                SizedBox(height: 2,),

                                if (tipoSelecionado != null)
                                  CamposPersonalizados(
                                    campos: campos,
                                    fieldControllers: fieldControllers,
                                    selecionarData: selecionarData,
                                    selecionarHorario: selecionarHorario,
                                    onChanged: _aoSelecionarClassificacaoManualmente,
                                  ),
                              ],
                            ),
                        ),

                            SizedBox(height: 15),

                            if (widget.memoryId != null) ...[
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: Theme.of(context).textTheme.bodyLarge?.color,
                              ),

                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: construirSecaoLembretes(),
                              ),
                            ],
                          ],
                        ),
                    ),
                ],
              ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: _podeSalvar ? _salvarRegistro : null,

                      style: OutlinedButton.styleFrom(
                        iconColor: Theme.of(context).textTheme.bodyLarge?.color,
                        iconSize: 50,
                        shape: CircleBorder(),
                      ),

                      child: _salvando
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]
      ),
    );
  }
}