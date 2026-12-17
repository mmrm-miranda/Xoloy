import 'package:flutter/material.dart';
import '../config/asistente_service.dart';
import '../core/theme/xoloy_colors.dart';
import 'mapa_usuario/mapa_usuario_screen.dart';

class ChatScreen extends StatefulWidget {
  /// true = Xolito habla como ayudante de negocio (Modo Tienda); false
  /// (por defecto) = habla como ayudante de compras (Modo Usuario). Decide
  /// tanto el prompt que usa el backend ([IntentAsistente]) como los accesos
  /// rápidos que se muestran aquí.
  final bool modoTienda;

  /// En qué sección de Modo Tienda estaba el negocio al abrir el chat
  /// ('almacen', 'ventas', 'entregas', 'adelantos', 'agenda'; ignorado si
  /// [modoTienda] es false). Decide cuál acceso rápido se ofrece primero,
  /// para no dar siempre el mismo orden sin importar desde dónde se abrió.
  final String? seccionTienda;

  const ChatScreen({super.key, this.modoTienda = false, this.seccionTienda});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isLoading = false;

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _controller.clear();
      _isLoading = true;
    });
    _scrollToBottom();

    // Se envía la conversación completa tal como está en pantalla; el backend
    // decide qué responder y aquí solo se muestra el resultado ya amigable.
    final historial = _messages
        .map((msg) => MensajeAsistente(texto: msg.text, deUsuario: msg.isUser))
        .toList();

    final resultado = await AsistenteService().responder(
      intent: widget.modoTienda
          ? IntentAsistente.chatTienda
          : IntentAsistente.chatGeneral,
      mensajes: historial,
    );

    setState(() {
      _messages.add(_ChatMessage(text: resultado.respuesta, isUser: false));
      _isLoading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color,
              child: const Icon(
                Icons.pets_rounded,
                color: XoloyColors.desertBloom,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Xolito',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Tu asistente de Xoloy',
                  style: TextStyle(fontSize: 11, color: XoloyColors.grisXolo),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1,
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? (widget.modoTienda
                      ? _buildEmptyStateTienda(color)
                      : _buildEmptyState(color))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return _buildTypingIndicator(color);
                      }
                      return _buildBubble(_messages[index], color);
                    },
                  ),
          ),
          _buildInputBar(color),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Color color) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.explore_outlined,
            size: 64,
            color: color.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          const Text(
            '¿Qué te gustaría hacer hoy?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          const Text(
            'Elige una idea o escribe tu pregunta.',
            textAlign: TextAlign.center,
            style: TextStyle(color: XoloyColors.grisXolo, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              _buildActivityButton(
                color,
                Icons.restaurant,
                'Comer rico',
                'salir a comer a un buen lugar',
              ),
              _buildActivityButton(
                color,
                Icons.museum,
                'Explorar',
                'conocer lugares turísticos y culturales',
              ),
              _buildActivityButton(
                color,
                Icons.shopping_bag,
                'Ir de compras',
                'ir de compras por la ciudad',
              ),
              _buildActivityButton(
                color,
                Icons.local_activity,
                'Entretenimiento',
                'buscar actividades de entretenimiento',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyStateTienda(Color color) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 64,
            color: color.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          const Text(
            '¿En qué te ayudo con tu negocio?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          const Text(
            'Elige una idea o escribe tu pregunta.',
            textAlign: TextAlign.center,
            style: TextStyle(color: XoloyColors.grisXolo, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final acceso in _accesosRapidosTienda(widget.seccionTienda))
                _buildActivityButton(color, acceso.$1, acceso.$2, acceso.$3),
            ],
          ),
        ],
      ),
    );
  }

  /// Los 4 accesos rápidos de Modo Tienda, con el más relevante a [seccion]
  /// (la sección de la que venía el dueño del negocio al abrir el chat)
  /// primero: así no se ofrece siempre el mismo orden sin importar desde
  /// dónde se abrió Xolito.
  List<(IconData, String, String)> _accesosRapidosTienda(String? seccion) {
    final accesos = [
      (
        Icons.inventory_2_outlined,
        'Cargar productos',
        'agregar o editar productos de mi catálogo en el punto de venta',
      ),
      (
        Icons.qr_code_rounded,
        'Cobrar con QR',
        'cobrar a un cliente con el QR de CoDi',
      ),
      (
        Icons.receipt_long_outlined,
        'Mis ventas',
        'entender el estado de mis ventas y cobros',
      ),
      (
        Icons.help_outline,
        'Dudas generales',
        'entender cómo funciona Xoloy para vender',
      ),
    ];
    final indicePrioritario = switch (seccion) {
      'almacen' => 0,
      'ventas' => 2,
      _ => null,
    };
    if (indicePrioritario == null) return accesos;
    final reordenados = [...accesos];
    reordenados.insert(0, reordenados.removeAt(indicePrioritario));
    return reordenados;
  }

  Widget _buildActivityButton(
    Color color,
    IconData icon,
    String label,
    String action,
  ) {
    return ElevatedButton.icon(
      onPressed: () {
        _controller.text = widget.modoTienda
            ? 'Hola, necesito ayuda para $action.'
            : 'Hola, me gustaría $action. ¿Qué lugares o negocios locales '
                  'me recomiendas?';
        _sendMessage();
      },
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: XoloyColors.desertLichen,
        foregroundColor: XoloyColors.paintedMesa,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildBubble(_ChatMessage msg, Color color) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: msg.isUser ? color : XoloyColors.tarjetaClara,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 18),
          ),
          border: msg.isUser
              ? null
              : Border.all(color: XoloyColors.desertLichen, width: 1),
          boxShadow: [
            BoxShadow(
              color: XoloyColors.adobeRidge.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: TextStyle(
                color: msg.isUser
                    ? XoloyColors.desertBloom
                    : XoloyColors.textoOscuro,
                fontSize: 14,
              ),
            ),
            if (!msg.isUser && !widget.modoTienda) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MapaUsuarioScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text(
                    'Ver ruta en el mapa',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: XoloyColors.canyonRust,
                    foregroundColor: XoloyColors.desertBloom,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator(Color color) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: XoloyColors.tarjetaClara,
          border: Border.all(color: XoloyColors.desertLichen, width: 1),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Dot(color: color, delay: 0),
            const SizedBox(width: 4),
            _Dot(color: color, delay: 200),
            const SizedBox(width: 4),
            _Dot(color: color, delay: 400),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(Color color) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: XoloyColors.adobeRidge.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onSubmitted: (_) => _sendMessage(),
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  hintText: 'Escribe tu pregunta...',
                  filled: true,
                  fillColor: XoloyColors.tarjetaClara,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: CircleAvatar(
                radius: 24,
                backgroundColor: color,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: XoloyColors.desertBloom,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        color: XoloyColors.desertBloom,
                        size: 20,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}

class _Dot extends StatefulWidget {
  final Color color;
  final int delay;
  const _Dot({required this.color, required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _anim = Tween(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: CircleAvatar(radius: 4, backgroundColor: widget.color),
    );
  }
}
