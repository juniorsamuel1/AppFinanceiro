import 'package:flutter/material.dart';

/// Tipos de alerta disponíveis
enum AlertType {
  success,
  error,
  warning,
  info,
  question,
}

/// Serviço de Alertas e Notificações (estilo SweetAlert2)
class AlertService {
  /// Mostra um alerta bonito (estilo SweetAlert2)
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    AlertType type = AlertType.info,
    String? confirmText,
    String? cancelText,
    bool showCancelButton = false,
    VoidCallback? onConfirm,
  }) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: !showCancelButton,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ícone do tipo de alerta
            _buildAlertIcon(type),
            const SizedBox(height: 16),
            
            // Título
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            
            // Mensagem
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            // Botões
            Row(
              mainAxisAlignment: showCancelButton
                  ? MainAxisAlignment.spaceEvenly
                  : MainAxisAlignment.center,
              children: [
                if (showCancelButton)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(cancelText ?? 'Cancelar'),
                    ),
                  ),
                if (showCancelButton) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true);
                      onConfirm?.call();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getColorForType(type),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(confirmText ?? 'OK'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Mostra alerta de sucesso
  static Future<void> success({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmText,
  }) async {
    await show(
      context: context,
      title: title,
      message: message,
      type: AlertType.success,
      confirmText: confirmText,
    );
  }

  /// Mostra alerta de erro
  static Future<void> error({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmText,
  }) async {
    await show(
      context: context,
      title: title,
      message: message,
      type: AlertType.error,
      confirmText: confirmText,
    );
  }

  /// Mostra alerta de confirmação
  static Future<bool> confirm({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmText,
    String? cancelText,
    AlertType type = AlertType.question,
  }) async {
    final result = await show(
      context: context,
      title: title,
      message: message,
      type: type,
      confirmText: confirmText,
      cancelText: cancelText,
      showCancelButton: true,
    );
    return result ?? false;
  }

  /// Mostra um snackbar (notificação toast)
  static void showSnackBar({
    required BuildContext context,
    required String message,
    AlertType type = AlertType.info,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _getIconForType(type),
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: _getColorForType(type),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        duration: duration,
        action: action,
      ),
    );
  }

  /// Constrói o ícone do alerta
  static Widget _buildAlertIcon(AlertType type) {
    final color = _getColorForType(type);
    final icon = _getIconForType(type);

    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 40,
        color: color,
      ),
    );
  }

  /// Retorna a cor para cada tipo de alerta
  static Color _getColorForType(AlertType type) {
    switch (type) {
      case AlertType.success:
        return Colors.green.shade600;
      case AlertType.error:
        return Colors.red.shade600;
      case AlertType.warning:
        return Colors.orange.shade600;
      case AlertType.info:
        return Colors.blue.shade600;
      case AlertType.question:
        return Colors.purple.shade600;
    }
  }

  /// Retorna o ícone para cada tipo de alerta
  static IconData _getIconForType(AlertType type) {
    switch (type) {
      case AlertType.success:
        return Icons.check_circle;
      case AlertType.error:
        return Icons.error;
      case AlertType.warning:
        return Icons.warning_amber;
      case AlertType.info:
        return Icons.info;
      case AlertType.question:
        return Icons.help_outline;
    }
  }
}

/// Widget de Toast Notification (notificação flutuante)
class ToastNotification extends StatelessWidget {
  final String message;
  final AlertType type;
  final VoidCallback? onClose;

  const ToastNotification({
    super.key,
    required this.message,
    this.type = AlertType.info,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AlertService._getColorForType(type),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            AlertService._getIconForType(type),
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onClose != null)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 20),
              onPressed: onClose,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }

  /// Mostra um toast animado
  static void show({
    required BuildContext context,
    required String message,
    AlertType type = AlertType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 16,
        left: 0,
        right: 0,
        child: Material(
          color: Colors.transparent,
          child: ToastNotification(
            message: message,
            type: type,
            onClose: () => overlayEntry.remove(),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);

    // Remove automaticamente após a duração
    Future.delayed(duration, () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }
}