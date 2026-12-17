import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:memora/services/embedding_service.dart';
import 'package:memora/services/ia_service.dart';

enum EstadoPreparacaoIA {
  verificando,
  baixando,
  semInternet,
  erro,
  pronto,
}

class StatusPreparacaoIA {
  final EstadoPreparacaoIA estado;
  final String mensagem;
  final double progresso;
  final String? modeloAtual;
  final bool visivel;

  const StatusPreparacaoIA({
    required this.estado,
    required this.mensagem,
    this.progresso = 0,
    this.modeloAtual,
    this.visivel = true,
  });
}

/// Coordena a disponibilidade local dos modelos durante a sessão autenticada.
class StatusIAService {
  StatusIAService._();
  static final StatusIAService instance = StatusIAService._();

  static const Duration _timeoutVerificacao = Duration(seconds: 20);
  static const Duration _timeoutConexao = Duration(seconds: 10);

  final ValueNotifier<StatusPreparacaoIA> status = ValueNotifier(
    const StatusPreparacaoIA(
      estado: EstadoPreparacaoIA.verificando,
      mensagem: 'Aguardando verificação dos modelos...',
    ),
  );

  Future<void>? _operacao;
  Timer? _timerOcultarPronto;

  Future<void> prepararModelos() {
    final operacaoAtual = _operacao;
    if (operacaoAtual != null) return operacaoAtual;

    final novaOperacao = _preparar();
    _operacao = novaOperacao;
    return novaOperacao.whenComplete(() {
      if (identical(_operacao, novaOperacao)) _operacao = null;
    });
  }

  Future<bool> _verificarModelo({
    required String nome,
    required Future<bool> Function() verificar,
  }) async {
    status.value = StatusPreparacaoIA(
      estado: EstadoPreparacaoIA.verificando,
      mensagem: 'Verificando $nome no dispositivo...',
      modeloAtual: nome,
    );

    try {
      return await verificar().timeout(_timeoutVerificacao);
    } on TimeoutException {
      throw TimeoutException('A verificação de $nome demorou mais que o esperado.');
    }
  }

  Future<void> _verificarInternet() async {
    status.value = const StatusPreparacaoIA(
      estado: EstadoPreparacaoIA.verificando,
      mensagem: 'Modelos ausentes. Verificando conexão com a internet...',
    );

    try {
      final resultado = await InternetAddress.lookup('huggingface.co')
          .timeout(_timeoutConexao);
      if (resultado.isEmpty) throw const SocketException('Sem resolução DNS.');
    } on SocketException {
      _semInternet();
      throw const _SemConexaoException();
    } on TimeoutException {
      _semInternet();
      throw const _SemConexaoException();
    }
  }

  Future<void> _preparar() async {
    // Depois de exibir o estado pronto nesta sessão, não volta a mostrá-lo
    // apenas porque outra tela solicitou a preparação dos modelos.
    if (status.value.estado == EstadoPreparacaoIA.pronto &&
        !status.value.visivel) {
      return;
    }

    _timerOcultarPronto?.cancel();

    try {
      final embeddings = EmbeddingService();
      final qwen = IaService();

      final embeddingExiste = await _verificarModelo(
        nome: 'EmbeddingGemma (classificação)',
        verificar: embeddings.modeloExiste,
      );
      final qwenExiste = await _verificarModelo(
        nome: 'Qwen (extração de campos)',
        verificar: qwen.modeloExiste,
      );

      if (!embeddingExiste || !qwenExiste) await _verificarInternet();

      if (!embeddingExiste) {
        await _baixar(
          nome: 'EmbeddingGemma (classificação)',
          baixar: (callback) => embeddings.baixarModelo(onProgress: callback),
        );
      }

      if (!qwenExiste) {
        await _baixar(
          nome: 'Qwen (extração de campos)',
          baixar: (callback) => qwen.baixarModelo(onProgress: callback),
        );
      }

      const statusPronto = StatusPreparacaoIA(
        estado: EstadoPreparacaoIA.pronto,
        mensagem: 'Os dois modelos estão instalados. A IA será carregada ao registrar.',
        progresso: 1,
      );
      status.value = statusPronto;

      // Mantém a mensagem por alguns segundos para permitir a leitura.
      // A visibilidade fica no serviço singleton, então não reaparece
      // quando o usuário apenas troca de tela.
      _timerOcultarPronto = Timer(const Duration(seconds: 5), () {
        final atual = status.value;
        if (atual.estado == EstadoPreparacaoIA.pronto) {
          status.value = StatusPreparacaoIA(
            estado: atual.estado,
            mensagem: atual.mensagem,
            progresso: atual.progresso,
            modeloAtual: atual.modeloAtual,
            visivel: false,
          );
        }
      });
    } on _SemConexaoException {
      // O estado de falta de internet já foi publicado.
    } on TimeoutException catch (erro) {
      debugPrint('Tempo esgotado ao verificar os modelos: $erro');
      status.value = StatusPreparacaoIA(
        estado: EstadoPreparacaoIA.erro,
        mensagem: '${erro.message ?? 'A verificação demorou demais.'} Toque em Tentar.',
      );
    } on SocketException catch (erro) {
      debugPrint('Sem conexão ao preparar modelos: $erro');
      _semInternet();
    } on HandshakeException catch (erro) {
      debugPrint('Falha TLS ao preparar modelos: $erro');
      _semInternet();
    } catch (erro, stack) {
      debugPrint('Erro ao preparar modelos de IA: $erro\n$stack');
      status.value = const StatusPreparacaoIA(
        estado: EstadoPreparacaoIA.erro,
        mensagem: 'Não foi possível verificar/baixar os modelos. Toque em Tentar.',
      );
    }
  }

  Future<void> _baixar({
    required String nome,
    required Future<void> Function(void Function(double)) baixar,
  }) async {
    status.value = StatusPreparacaoIA(
      estado: EstadoPreparacaoIA.baixando,
      mensagem: 'Baixando $nome...',
      modeloAtual: nome,
    );

    await baixar((p) {
      status.value = StatusPreparacaoIA(
        estado: EstadoPreparacaoIA.baixando,
        mensagem: 'Baixando $nome...',
        modeloAtual: nome,
        progresso: p.clamp(0.0, 1.0),
      );
    });
  }

  void _semInternet() {
    status.value = const StatusPreparacaoIA(
      estado: EstadoPreparacaoIA.semInternet,
      mensagem: 'Sem internet. Conecte-se para baixar os modelos de IA.',
    );
  }
}

class _SemConexaoException implements Exception {
  const _SemConexaoException();
}
