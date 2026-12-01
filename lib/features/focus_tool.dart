import 'package:material_ui/material_ui.dart';

import '../core/focus_controller.dart';
import 'feature_support.dart';

class FocusTool extends StatelessWidget {
  const FocusTool({required this.controller, super.key});
  final FocusController controller;

  @override
  Widget build(BuildContext context) {
    final seconds = controller.remainingSeconds;
    final display =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final paused =
        !controller.isRunning &&
        seconds > 0 &&
        seconds < controller.durationMinutes * 60;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text(
            'TEMPO DA SESSÃO',
            style: TextStyle(
              color: novaMuted,
              fontWeight: FontWeight.w700,
              fontSize: 9,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 170,
            height: 170,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: controller.progress,
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                    backgroundColor: const Color(0xFFE9EDF5),
                    color: novaBlue,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 150,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          display,
                          style: const TextStyle(
                            color: novaInk,
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.isRunning
                              ? 'Concentre-se no agora'
                              : seconds == 0
                              ? 'Sessão concluída!'
                              : paused
                              ? 'Uma pausa para respirar'
                              : 'Seu momento de foco',
                          style: const TextStyle(
                            fontSize: 10,
                            color: novaMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final minutes in const [5, 15, 25, 50])
                ChoiceChip(
                  label: Text(
                    '$minutes min',
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: controller.durationMinutes == minutes,
                  onSelected: controller.isRunning
                      ? null
                      : (_) => controller.setDuration(minutes),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FilledButton.icon(
                  onPressed: () {
                    if (controller.isRunning) {
                      controller.pause();
                    } else if (paused) {
                      controller.resume();
                    } else {
                      controller.start();
                    }
                  },
                  icon: Icon(
                    controller.isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 20,
                  ),
                  label: Text(
                    controller.isRunning
                        ? 'Pausar'
                        : paused
                        ? 'Continuar'
                        : 'Iniciar foco',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                onPressed: controller.reset,
                tooltip: 'Reiniciar timer',
                icon: const Icon(Icons.restart_alt, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F8F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.spa_outlined,
                  size: 17,
                  color: Color(0xFF33856D),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${controller.completedSessions} ${controller.completedSessions == 1 ? 'sessão concluída' : 'sessões concluídas'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF33856D),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Escolha uma tarefa. Silencie as distrações.\nO tempo é atualizado ao voltar ao app.\nEste MVP não envia alertas em segundo plano.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: novaMuted, height: 1.6),
          ),
        ],
      ),
    );
  }
}
