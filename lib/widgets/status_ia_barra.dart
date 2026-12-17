import 'package:flutter/material.dart';
import 'package:memora/services/status_ia_service.dart';

/// Indicador compacto e persistente da disponibilidade dos modelos locais.
class StatusIABarra extends StatelessWidget {
  const StatusIABarra({super.key});

  @override
  Widget build(BuildContext context) {
    final servico = StatusIAService.instance;

    return ValueListenableBuilder<StatusPreparacaoIA>(
      valueListenable: servico.status,
      builder: (context, status, _) {
        if (!status.visivel) return const SizedBox.shrink();

        final tema = Theme.of(context);
        final cor = switch (status.estado) {
          EstadoPreparacaoIA.semInternet || EstadoPreparacaoIA.erro => tema.colorScheme.error,
          EstadoPreparacaoIA.pronto => Colors.green.shade700,
          _ => tema.colorScheme.primary,
        };
        final baixando = status.estado == EstadoPreparacaoIA.baixando;
        final precisaTentar = status.estado == EstadoPreparacaoIA.semInternet ||
            status.estado == EstadoPreparacaoIA.erro;

        return Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: tema.colorScheme.surface.withValues(alpha: 0.98),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cor.withValues(alpha: 0.55)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      switch (status.estado) {
                        EstadoPreparacaoIA.pronto => Icons.check_circle_outline,
                        EstadoPreparacaoIA.semInternet => Icons.wifi_off,
                        EstadoPreparacaoIA.erro => Icons.error_outline,
                        EstadoPreparacaoIA.baixando => Icons.downloading,
                        EstadoPreparacaoIA.verificando => Icons.hourglass_top,
                      },
                      size: 19,
                      color: cor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status.mensagem,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tema.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (baixando)
                      Text(
                        '${(status.progresso * 100).round()}%',
                        style: tema.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: cor,
                        ),
                      ),
                    if (precisaTentar)
                      TextButton(
                        onPressed: servico.prepararModelos,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                        ),
                        child: const Text('Tentar'),
                      ),
                  ],
                ),
                if (baixando) ...[
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: status.progresso,
                      minHeight: 4,
                      backgroundColor: cor.withValues(alpha: 0.13),
                      color: cor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
