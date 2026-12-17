import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:memora/models/sugestao_ia.dart';
import 'package:memora/services/embedding_service.dart';

class _Opcao {
  final String categoria;
  final String? tipo;
  final bool ehGeral;
  final String texto;
  Float32List? vetor;

  _Opcao({
    required this.categoria,
    required this.tipo,
    required this.ehGeral,
    required this.texto,
  });

  String get rotulo => tipo == null ? categoria : '$categoria > $tipo';
}

class ResultadoClassificacao {
  final SugestaoIA sugestao;

  /// As melhores opções com a pontuação de cada uma (para diagnóstico).
  final List<MapEntry<String, double>> ranking;

  const ResultadoClassificacao(this.sugestao, this.ranking);
}

/// Escolhe categoria e tipo comparando o texto do registro com a descrição
/// de cada opção do usuário, sem gerar texto.
class ClassificadorService {
  static final ClassificadorService _instancia = ClassificadorService._();
  factory ClassificadorService() => _instancia;
  ClassificadorService._();

  // Ajustes calibrados com os testes (ver registro de pontuações no log).
  // Valor somado à pontuação de Geral: positivo favorece Geral.
  static const double bonusGeral = 0.0;

  // Se a melhor opção ficar abaixo disso, o registro vai para Geral.
  static const double limiarGeral = 0.20;

  final EmbeddingService _embeddings = EmbeddingService();

  List<_Opcao> _opcoes = [];
  String? _assinatura;
  Future<void>? _preparo;

  String _norm(String texto) => texto.trim().toLowerCase();

  List<_Opcao> _montarOpcoes(List<Map<String, dynamic>> estrutura) {
    final opcoes = <_Opcao>[];

    for (final categoria in estrutura) {
      final nomeCategoria = categoria['name'].toString();
      final descricaoCategoria =
          categoria['description']?.toString().trim() ?? '';
      final ehGeral = _norm(nomeCategoria) == 'geral';
      final tipos = (categoria['types'] as List?) ?? [];

      if (tipos.isEmpty) {
        final descricao = descricaoCategoria.isEmpty
            ? nomeCategoria
            : descricaoCategoria;

        opcoes.add(
          _Opcao(
            categoria: nomeCategoria,
            tipo: null,
            ehGeral: ehGeral,
            texto: 'title: $nomeCategoria | text: $descricao',
          ),
        );
        continue;
      }

      for (final tipo in tipos) {
        final mapa = tipo as Map;
        final nomeTipo = mapa['name'].toString();
        final descricaoTipo = mapa['description']?.toString().trim() ?? '';

        final campos = ((mapa['fields'] as List?) ?? [])
            .map((c) => (c as Map)['name'].toString())
            .join(', ');

        final partesDescricao = <String>[];
        if (descricaoCategoria.isNotEmpty) {
          partesDescricao.add('Categoria: $descricaoCategoria');
        }
        if (descricaoTipo.isNotEmpty) {
          partesDescricao.add('Tipo: $descricaoTipo');
        }
        if (campos.isNotEmpty) {
          partesDescricao.add('Campos: $campos');
        }

        // Fallback para registros antigos sem descrição.
        if (partesDescricao.isEmpty) {
          partesDescricao.add('Categoria $nomeCategoria, tipo $nomeTipo');
        }

        opcoes.add(
          _Opcao(
            categoria: nomeCategoria,
            tipo: nomeTipo,
            ehGeral: ehGeral,
            texto:
                'title: $nomeCategoria > $nomeTipo | text: '
                '${partesDescricao.join('. ')}.',
          ),
        );
      }
    }

    return opcoes;
  }

  /// Calcula os vetores das opções. Só refaz se a estrutura mudou.
  Future<void> preparar(List<Map<String, dynamic>> estrutura) {
    final opcoes = _montarOpcoes(estrutura);
    final assinatura = opcoes.map((o) => o.texto).join('\n');

    if (assinatura == _assinatura) return _preparo ?? Future.value();

    _assinatura = assinatura;
    _opcoes = opcoes;

    return _preparo = _calcular(opcoes).catchError((Object erro) {
      // Permite tentar de novo na próxima chamada.
      _assinatura = null;
      throw erro;
    });
  }

  Future<void> _calcular(List<_Opcao> opcoes) async {
    final cronometro = Stopwatch()..start();
    final vetores = await _embeddings.embedDocumentos(
      opcoes.map((o) => o.texto).toList(),
    );

    for (var i = 0; i < opcoes.length; i++) {
      opcoes[i].vetor = vetores[i];
    }

    debugPrint(
      'Embeddings: ${opcoes.length} opções em '
      '${cronometro.elapsedMilliseconds} ms',
    );
  }

  Future<ResultadoClassificacao> classificar({
    required String conteudo,
    required List<Map<String, dynamic>> estrutura,
  }) async {
    await preparar(estrutura);

    final consulta = await _embeddings.embedConsulta(conteudo);

    final pontuacoes = <MapEntry<_Opcao, double>>[];
    for (final opcao in _opcoes) {
      final vetor = opcao.vetor;
      if (vetor == null) continue;

      var pontos = EmbeddingService.similaridade(consulta, vetor);
      if (opcao.ehGeral) pontos += bonusGeral;
      pontuacoes.add(MapEntry(opcao, pontos));
    }

    if (pontuacoes.isEmpty) {
      return const ResultadoClassificacao(SugestaoIA(), []);
    }

    pontuacoes.sort((a, b) => b.value.compareTo(a.value));

    final melhorRanking = pontuacoes.first;

    var escolhida = pontuacoes.first;
    if (escolhida.value < limiarGeral) {
      final geral = pontuacoes.where((p) => p.key.ehGeral);
      if (geral.isNotEmpty) escolhida = geral.first;
    }

    final ranking = pontuacoes
        .take(3)
        .map((p) => MapEntry(p.key.rotulo, p.value))
        .toList();

    debugPrint(
      'Melhor ranking: ${melhorRanking.key.rotulo} '
      '(${melhorRanking.value.toStringAsFixed(3)})',
    );

    debugPrint(
      'Resultado final: ${escolhida.key.rotulo}',
    );

    return ResultadoClassificacao(
      SugestaoIA(categoria: escolhida.key.categoria, tipo: escolhida.key.tipo),
      ranking,
    );
  }

  /// Roda uma lista de frases e mostra acertos e pontuações no log.
  Future<void> testar({
    required List<Map<String, dynamic>> estrutura,
    required Map<String, String> casos,
  }) async {
    await preparar(estrutura);

    var acertos = 0;
    for (final caso in casos.entries) {
      final cronometro = Stopwatch()..start();
      final resultado = await classificar(
        conteudo: caso.key,
        estrutura: estrutura,
      );
      final ms = cronometro.elapsedMilliseconds;

      final s = resultado.sugestao;
      final obtido = s.tipo == null
          ? '${s.categoria}'
          : '${s.categoria} > ${s.tipo}';
      final ok = obtido.startsWith(caso.value);
      if (ok) acertos++;

      final placar = resultado.ranking
          .map((r) => '${r.key}=${r.value.toStringAsFixed(3)}')
          .join(' | ');

      debugPrint(
        'TESTE ${ok ? "OK" : "ERRO"} ($ms ms): ${caso.key} '
        '=> $obtido  [esperado: ${caso.value}]  $placar',
      );
    }

    debugPrint('TESTE: $acertos de ${casos.length}');
  }
}