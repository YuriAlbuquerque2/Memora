import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:memora/models/sugestao_ia.dart';
import 'package:path_provider/path_provider.dart';

class IaService {
  // Uma única instância no app: o modelo é carregado só uma vez.
  static final IaService _instancia = IaService._();
  factory IaService() => _instancia;
  IaService._();

  static const String _nomeModelo = 'qwen2.5-1.5b-instruct-q4_k_m.gguf';

  static const String _urlModelo =
      'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf';

  final LlamaController _controller = LlamaController();

  bool _modeloCarregado = false;
  bool get modeloCarregado => _modeloCarregado;

  Future<void>? _carregamento;
  Future<void>? _descarregamento;
  Future<void>? _download;
  Future<void> _fila = Future.value(); // uma geração por vez
  int _cancelamentos = 0;

  Future<File> _obterArquivoModelo() async {
    final diretorio = await getApplicationSupportDirectory();

    return File('${diretorio.path}/$_nomeModelo');
  }

  Future<bool> modeloExiste() async {
    final arquivo = await _obterArquivoModelo();

    return arquivo.existsSync() && await arquivo.length() > 0;
  }

  Future<void> baixarModelo({
    void Function(double progresso)? onProgress,
  }) {
    return _download ??= _baixarModelo(onProgress).whenComplete(() {
      _download = null;
    });
  }

  Future<void> _baixarModelo(void Function(double)? onProgress) async {
    final arquivo = await _obterArquivoModelo();

    if (await arquivo.exists() && await arquivo.length() > 0) {
      return;
    }

    final arquivoTemporario = File('${arquivo.path}.part');

    final cliente = HttpClient();

    try {
      final requisicao = await cliente.getUrl(Uri.parse(_urlModelo));
      final resposta = await requisicao.close();

      if (resposta.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Falha ao baixar modelo. HTTP ${resposta.statusCode}',
        );
      }

      final tamanhoTotal = resposta.contentLength;
      var tamanhoRecebido = 0;

      final sink = arquivoTemporario.openWrite();

      try {
        await for (final parte in resposta) {
          sink.add(parte);
          tamanhoRecebido += parte.length;

          if (tamanhoTotal > 0) {
            onProgress?.call(tamanhoRecebido / tamanhoTotal);
          }
        }

        await sink.flush();
      } finally {
        await sink.close();
      }

      if (tamanhoTotal > 0 && tamanhoRecebido != tamanhoTotal) {
        throw const HttpException('Download incompleto.');
      }

      await arquivoTemporario.rename(arquivo.path);
      onProgress?.call(1.0);
    } catch (_) {
      if (await arquivoTemporario.exists()) {
        await arquivoTemporario.delete();
      }

      rethrow;
    } finally {
      cliente.close(force: true);
    }
  }

  Future<void> carregarModelo({void Function(double progresso)? onProgress}) async {
    // Não inicia um carregamento enquanto o descarregamento anterior termina.
    final descarregamento = _descarregamento;
    if (descarregamento != null) await descarregamento;

    if (_modeloCarregado) return;

    // Chamadas simultâneas aguardam o mesmo carregamento.
    await (_carregamento ??= _carregar(onProgress).whenComplete(() {
      _carregamento = null;
    }));
  }

  Future<void> _carregar(void Function(double)? onProgress) async {
    final arquivo = await _obterArquivoModelo();

    if (!await arquivo.exists()) {
      throw Exception('O modelo ainda não foi baixado.');
    }

    final inscricao = _controller.loadProgress.listen((p) {
      onProgress?.call(p);
    });

    try {
      // O plugin é compilado sem Vulkan, então roda só na CPU.
      await _controller.loadModel(
        modelPath: arquivo.path,
        threads: 4,
        contextSize: 2048,
        gpuLayers: 0,
      );
      _modeloCarregado = true;
      onProgress?.call(1.0);
    } finally {
      await inscricao.cancel();
    }
  }

  /// Interrompe a geração atual e descarta as que estão na fila.
  Future<void> pararGeracao() async {
    _cancelamentos++;
    await _controller.stop();
  }

  /// Descarrega o Qwen e libera os recursos nativos.
  /// Aguarda um eventual carregamento em andamento antes de liberar.
  Future<void> descarregarModelo() {
    return _descarregamento ??= _descarregarModelo().whenComplete(() {
      _descarregamento = null;
    });
  }

  Future<void> _descarregarModelo() async {
    final carregamento = _carregamento;
    if (carregamento != null) {
      try {
        await carregamento;
      } catch (_) {
        // Se o carregamento falhou, não há modelo válido para liberar.
      }
    }

    if (!_modeloCarregado) return;

    await pararGeracao();
    await _controller.unloadModel();
    _modeloCarregado = false;
  }

  /// Ao sair da tela, interrompe a geração e libera o modelo da memória.
  Future<void> dispose() => descarregarModelo();

  Future<String> gerarResposta(String mensagem, {int maxTokens = 256}) async {
    if (!_modeloCarregado) {
      throw Exception('O modelo ainda não foi carregado.');
    }

    final pedido = _cancelamentos;
    final anterior = _fila;
    final liberar = Completer<void>();
    _fila = liberar.future;

    try {
      // Só começa quando a geração anterior terminar de verdade.
      await anterior;
      if (pedido != _cancelamentos) throw Exception('Geração cancelada.');

      await _controller.clearContext();
      if (pedido != _cancelamentos) throw Exception('Geração cancelada.');

      final cronometro = Stopwatch()..start();
      final resultado = StringBuffer();

      await for (final token in _controller.generateChat(
        messages: [
          ChatMessage(
            role: 'system',
            content: 'Você é o assistente local do aplicativo Memora. '
                'Responda em português brasileiro de forma objetiva.',
          ),
          ChatMessage(role: 'user', content: mensagem),
        ],
        template: 'chatml',
        maxTokens: maxTokens,
        temperature: 0.1,
        // Sempre o token mais provável: mesma entrada, mesma resposta.
        topK: 1,
        // Sem penalidade: a IA precisa copiar nomes e trechos do texto.
        repeatPenalty: 1.0,
      )) {
        resultado.write(token);
      }

      if (pedido != _cancelamentos) throw Exception('Geração cancelada.');

      debugPrint('IA: ${cronometro.elapsedMilliseconds} ms -> $resultado');
      return resultado.toString().trim();
    } finally {
      liberar.complete();
    }
  }

  
  Future<SugestaoIA> classificarMemoria({
    required String conteudo,
    required List<Map<String, dynamic>> estrutura,
  }) async {
    String linha(Map<String, dynamic> categoria) {
      final tipos = (categoria['types'] as List?) ?? [];
      final nomes = tipos.map((t) => (t as Map)['name']).join(', ');

      return '- ${categoria['name']}: ${nomes.isEmpty ? '(sem tipos)' : nomes}';
    }

    bool ehGeral(Map<String, dynamic> c) =>
        _normalizar(c['name'].toString()) == 'geral';

    final opcoes = estrutura
        .where((c) => !ehGeral(c))
        .map(linha)
        .join('\n');

    final geral = estrutura
        .where(ehGeral)
        .map(linha)
        .join();

    final prompt = '''
    Classifique a memória do usuário na categoria e no tipo mais adequados.

    Analise o significado completo da mensagem antes de escolher.

    REGRAS:
    - Considere o contexto e a intenção, não apenas palavras-chave.
    - Identifique o assunto principal e a natureza do registro.
    - Diferencie ações planejadas, em andamento e concluídas.
    - Diferencie informações, ideias, tarefas, compromissos, aquisições e acontecimentos.
    - Considere todas as categorias disponíveis, inclusive as personalizadas.
    - Não presuma que nomes de categorias e tipos possuem significados universais.
    - Escolha o tipo que melhor representa o que está sendo registrado, não apenas o assunto mencionado.
    - Prefira tipos específicos a tipos genéricos quando forem adequados.
    - Em Compras, diferencie produtos, listas de compras e aquisições já realizadas.
    - Uma intenção de comprar ou uma lista de produtos nunca representa uma compra realizada.
    - Utilize exclusivamente as combinações disponíveis.
    - Utilize Geral quando nenhuma categoria específica representar adequadamente a memória, mesmo que o assunto seja identificável.
    - Não force uma categoria específica apenas por existir alguma associação entre o assunto e ela.
    - Não escolha Geral quando existir uma categoria específica claramente adequada.

    CATEGORIAS E TIPOS:
    $opcoes

    ALTERNATIVA GERAL:
    $geral

    MEMÓRIA:
    $conteudo

    Responda somente com JSON válido, sem explicações:
    {"categoria":"nome exato","tipo":"nome exato"}
    ''';

    // Gramática: somente combinações existentes no banco.
    final alternativas = <String>[];

    for (final categoria in estrutura) {
      final tipos = (categoria['types'] as List?) ?? [];

      final nomes = tipos.isEmpty
          ? <Object?>[null]
          : tipos.map<Object?>((t) => (t as Map)['name']).toList();

      for (final tipo in nomes) {
        final json = jsonEncode({
          'categoria': categoria['name'],
          'tipo': tipo,
        });

        alternativas.add(jsonEncode(json));
      }
    }

    final gramatica = 'root ::= ${alternativas.join(' | ')}';

    final resposta = await gerarResposta(
      '$prompt<<GBNF>>$gramatica<<END>>',
      maxTokens: 96,
    );

    return SugestaoIA.fromText(resposta);
  }


  Future<Map<String, String?>> extrairCampos({
    required String conteudo,
    required String categoriaNome,
    required String tipoNome,
    required List<Map<String, dynamic>> campos,
  }) async {
    final valores = <String, String?>{};
    final pendentes = <Map<String, dynamic>>[];

    // Contas de data e horário são mais confiáveis em código.
    final data = interpretarDataRelativa(conteudo);
    final hora = extrairHorario(conteudo);
    final umaData = campos.where((c) => c['field_type'] == 'date').length == 1;
    final umaHora = campos.where((c) => c['field_type'] == 'time').length == 1;

    for (final campo in campos) {
      final nome = campo['name'].toString();
      final tipo = campo['field_type'].toString();
      final valor = tipo == 'date' && umaData
          ? data
          : (tipo == 'time' && umaHora ? hora : null);

      valores[nome] = valor;
      if (valor == null) pendentes.add(campo);
    }

    if (pendentes.isEmpty) return valores;

    final lista = pendentes
        .map((c) => '- ${c['name']} (${c['field_type']})')
        .join('\n');

    final prompt = '''
      Você está preenchendo os campos de um registro do aplicativo Memora.

      CLASSIFICAÇÃO DO REGISTRO:
      Categoria: "$categoriaNome"
      Tipo: "$tipoNome"

      CONTEÚDO ORIGINAL:
      $conteudo

      CAMPOS QUE DEVEM SER PREENCHIDOS:
      $lista

      REGRAS:
      - Preencha somente informações que estejam presentes ou claramente implícitas no conteúdo original.
      - Não invente, suponha ou complete informações com conhecimento externo.
      - Se não houver informação suficiente para preencher um campo, retorne null.
      - Considere o contexto da mensagem para identificar a qual campo cada informação pertence.
      - Não utilize uma informação em um campo apenas porque ela parece relacionada ao nome desse campo.
      - O assunto mencionado pode ser utilizado como informação quando for claramente o que o campo solicita. Por exemplo: em "prova de Engenharia de Software", o valor de Disciplina é "Engenharia de Software".
      - Locais devem ser lugares físicos mencionados no texto, como salas, blocos, lojas ou endereços.
      - Não confunda o local de realização de uma atividade com o destino de uma viagem.
      - Datas devem estar no formato DD/MM/YYYY.
      - Horários devem estar no formato HH:mm.
      - Hoje é ${_formatarData(DateTime.now())}.

      ${data == null ? '' : 'Uma data foi identificada pelo processamento do aplicativo: $data. Utilize-a somente no campo ao qual ela corresponde.'}

      FORMATO DA RESPOSTA:
      Retorne exclusivamente um JSON válido.
      Utilize os nomes exatos dos campos como chaves.
      Os valores devem ser strings ou null.

      Exemplo:
      {"Local":"Sala 03","Disciplina":"Engenharia de Software","Professor":null}
      ''';

    final resposta = await gerarResposta(prompt, maxTokens: 160);
    final inicio = resposta.indexOf('{');
    final fim = resposta.lastIndexOf('}');

    final retornados = <String, dynamic>{};
    if (inicio != -1 && fim > inicio) {
      final json = jsonDecode(resposta.substring(inicio, fim + 1));
      if (json is Map) {
        final mapa = json['campos'] is Map ? json['campos'] as Map : json;
        for (final item in mapa.entries) {
          retornados[item.key.toString().trim().toLowerCase()] = item.value;
        }
      }
    }

    for (final campo in pendentes) {
      final nome = campo['name'].toString();
      final tipo = campo['field_type'].toString();
      final bruto = retornados[nome.trim().toLowerCase()];
      var texto =
          (bruto is List ? bruto.join(', ') : bruto?.toString())?.trim();

      if (texto != null && (texto.isEmpty || texto.toLowerCase() == 'null')) {
        texto = null;
      }
      if (texto != null && tipo == 'date' && !_dataValida(texto)) texto = null;
      if (texto != null &&
          tipo == 'time' &&
          !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(texto)) {
        texto = null;
      }

      if (texto != null &&
          (tipo == 'text' || tipo == 'number') &&
          !_estaNoTexto(texto, conteudo)) {
        texto = null;
      }

      // A regra em Dart só entra se a IA deixar o Local vazio.
      if (texto == null && nome.toLowerCase() == 'local') {
        texto = extrairLocal(conteudo);
      }

      valores[nome] = texto;
    }

    return valores;
  }

  String _normalizar(String texto) =>
      texto.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  // Exige que as palavras do valor existam no registro, em qualquer ordem.
  bool _estaNoTexto(String valor, String conteudo) {
    final regex = RegExp(r'[\p{L}\p{N}]+', unicode: true);
    Iterable<String> palavras(String t) =>
        regex.allMatches(t.toLowerCase()).map((m) => m.group(0)!);

    final doTexto = palavras(conteudo).toSet();
    final doValor = palavras(valor)
        .where((p) => p.length > 2 || int.tryParse(p) != null)
        .toList();

    return doValor.isNotEmpty && doValor.every(doTexto.contains);
  }

  String _formatarData(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  bool _dataValida(String texto) {
    final m = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(texto);
    if (m == null) return false;
    final data = DateTime(
      int.parse(m.group(3)!),
      int.parse(m.group(2)!),
      int.parse(m.group(1)!),
    );
    return _formatarData(data) == texto;
  }

  String? interpretarDataRelativa(String conteudo) {
    final texto = conteudo.toLowerCase();
    int? dias;

    if (texto.contains('depois de amanhã')) {
      dias = 2;
    } else if (texto.contains('amanhã')) {
      dias = 1;
    } else if (texto.contains('hoje')) {
      dias = 0;
    } else if (texto.contains('ontem')) {
      dias = -1;
    }

    if (dias == null) return null;
    return _formatarData(DateTime.now().add(Duration(days: dias)));
  }

  String? extrairHorario(String conteudo) {
    final m = RegExp(
      r'(?:^|\s)(?:às|as)\s+([01]?\d|2[0-3])\s*(?:h|:)\s*([0-5]\d)?',
      caseSensitive: false,
    ).firstMatch(conteudo);

    if (m == null) return null;
    return '${m.group(1)!.padLeft(2, '0')}:${m.group(2) ?? '00'}';
  }

  String? extrairLocal(String conteudo) {
    final regex = RegExp(
      r'\b(sala\s+\d+|'
      r'bloco\s+[a-z0-9]+|'
      r'laboratório\s+[a-z0-9]+|'
      r'laboratorio\s+[a-z0-9]+|'
      r'auditório|auditorio|'
      r'faculdade|universidade|'
      r'escola)\b',
      caseSensitive: false,
    );

    final resultado = regex.firstMatch(conteudo);

    if (resultado == null) return null;

    final local = resultado.group(0)!.trim();

    return local[0].toUpperCase() + local.substring(1);
  }
}