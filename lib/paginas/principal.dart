import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'inicio/calendario_mantenimientos.dart';
import 'package:flutter/services.dart';
import '../widgets/notificaciones_modal.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:open_file/open_file.dart';

class PrincipalPage extends StatefulWidget {
  const PrincipalPage({super.key});

  @override
  State<PrincipalPage> createState() => _PrincipalPageState();
}

class _PrincipalPageState extends State<PrincipalPage>
    with SingleTickerProviderStateMixin {
  int _userLevel = 1;

  // Añade estos controladores
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
    _verificarUsuarioAprobado();

    // Inicializa el controlador primero
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    // Luego inicializa la animación
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    // Añade el listener después de la inicialización
    _scaleAnimation.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        _animationController.forward();
      }
    });

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _verificarUsuarioAprobado() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      if (!userDoc.exists || !(userDoc.data()?['aprobado'] ?? false)) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      }
    }
  }

  Future<void> _getUserLevel() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      if (mounted) {
        setState(() {
          _userLevel = userDoc.data()?['nivel'] ?? 1;
        });
      }
    }
  }

  // Reemplaza el IconButton en el AppBar con este nuevo widget
  Widget _buildNotificationIcon() {
    // Si el usuario es nivel 1, no mostramos el icono
    if (_userLevel == 1) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<bool>(
      stream: NotificacionesModal.hasNotifications(),
      builder: (context, snapshot) {
        final hasNotifications = snapshot.data ?? false;

        return ScaleTransition(
          scale: hasNotifications
              ? _scaleAnimation
              : const AlwaysStoppedAnimation(1.0),
          child: IconButton(
            icon: Icon(
              hasNotifications
                  ? Icons.notifications_active
                  : Icons.notifications_outlined,
              color: hasNotifications
                  ? const Color(0xFFFFD700) // Color dorado
                  : Colors.white,
              size: 28,
            ),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => const NotificacionesModal(),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        toolbarHeight: 80,
        leadingWidth: 87,
        leading: Padding(
          padding: const EdgeInsets.only(left: 3.0),
          child: Image.asset(
            'assets/logo_blanco.png',
            fit: BoxFit.contain,
          ),
        ),
        title: const Padding(
          padding: EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            'Servicios Nissi',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 30.0,
            ),
            softWrap: true,
            overflow: TextOverflow.visible,
            maxLines: 2,
            textAlign: TextAlign.center,
          ),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        actions: [
          if (_userLevel > 1) // Solo mostrar si el nivel es mayor a 1
            Padding(
              padding: const EdgeInsets.only(right: 4.0),
              child: _buildNotificationIcon(),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(
                Icons.help_outline,
                color: Colors.white,
                size: 28,
              ),
              onPressed: () async {
                try {
                  // Obtener el directorio temporal
                  final directory = await getApplicationDocumentsDirectory();
                  final filePath = '${directory.path}/Manual_de_usuario.pdf';

                  // Copiar el archivo desde assets al almacenamiento local
                  final byteData =
                      await rootBundle.load('assets/Manual_de_usuario.pdf');
                  final file = File(filePath);
                  await file.writeAsBytes(byteData.buffer.asUint8List(
                      byteData.offsetInBytes, byteData.lengthInBytes));

                  // Abrir el PDF
                  if (!context.mounted) return;
                  await OpenFile.open(filePath);
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error al abrir el manual: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            ),
          ),
        ],
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            // Calendario - visible para usuarios nivel > 1
            if (_userLevel > 1) const CalendarioMantenimientos(clientId: 'all'),
            const SizedBox(height: 16),
            // Grid de iconos
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount:
                  MediaQuery.of(context).orientation == Orientation.portrait
                      ? 2
                      : 3,
              crossAxisSpacing: 12.0,
              mainAxisSpacing: 12.0,
              childAspectRatio: 1.3,
              children: [
                // Clientes - visible para nivel >= 2
                if (_userLevel >= 2)
                  _buildGridItem(
                    context,
                    icon: Icons.people,
                    label: 'Clientes',
                    route: '/clientes',
                  ),
                // Servicios - visible para todos
                _buildGridItem(
                  context,
                  icon: Icons.construction,
                  label: 'Servicios',
                  route: '/presupuestos',
                ),
                // Registros - visible para todos
                _buildGridItem(
                  context,
                  icon: Icons.note_add,
                  label: 'Registros',
                  route: '/registros',
                ),
                // Usuarios - SOLO nivel 3
                if (_userLevel == 3)
                  _buildGridItem(
                    context,
                    icon: Icons.lock_person_outlined,
                    label: 'Usuarios',
                    route: '/usuarios',
                  ),
                // Historial - SOLO nivel 3
                if (_userLevel == 3)
                  _buildGridItem(
                    context,
                    icon: Icons.history,
                    label: 'Historial',
                    route: '/historial',
                  ),
                // Recibos - visible para nivel >= 2
                if (_userLevel >= 2)
                  _buildGridItem(
                    context,
                    icon: Icons.attach_money,
                    label: 'Recibos',
                    route: '/recibos',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridItem(BuildContext context,
      {required IconData icon, required String label, required String route}) {
    return InkWell(
      onTap: () async {
        await Navigator.pushNamed(context, route);
      },
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 50, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(height: 8.0),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
