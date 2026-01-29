import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../servicios_fb/fb_account_locks.dart';

class NotificacionesModal extends StatefulWidget {
  const NotificacionesModal({super.key});

  static Stream<bool> hasNotifications() {
    final firestore = FirebaseFirestore.instance;

    return Stream.fromFutures([
      firestore
          .collection('usuarios')
          .where('aprobado', isEqualTo: false)
          .count()
          .get(),
      firestore.collectionGroup('presupuesto').count().get(),
      firestore
          .collectionGroup('presupuesto')
          .where('terminado', isEqualTo: true)
          .count()
          .get(),
      firestore
          .collectionGroup('factura')
          .where('facturado', isEqualTo: false)
          .count()
          .get(),
    ]).map((snapshot) => snapshot.count > 0);
  }

  @override
  State<NotificacionesModal> createState() => _NotificacionesModalState();
}

class _NotificacionesModalState extends State<NotificacionesModal> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final bool _isLoading = false;
  int _userLevel = 1;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
  }

  Future<void> _getUserLevel() async {
    final userDoc = await _firestore
        .collection('usuarios')
        .doc(_auth.currentUser?.uid)
        .get();

    if (mounted) {
      setState(() {
        _userLevel = userDoc.data()?['nivel'] ?? 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Encabezado
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                Image.asset(
                  'assets/logo_blanco.png',
                  fit: BoxFit.contain,
                  width: 40,
                  height: 40,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Notificaciones',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24.0,
                    ),
                  ),
                ),
                if (_isLoading)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          // Contenido
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildMantenimientosNotifications(),
                  if (_userLevel == 3) _buildUsuariosPendientesNotifications(),
                  if (_userLevel == 3) _buildCuentasBloqueadasNotifications(),
                  _buildPresupuestosNuevosNotifications(),
                  _buildServiciosTerminadosNotifications(),
                  _buildFacturasNoEmitidasNotifications(),
                  const SizedBox(height: 16), // Espacio al final
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMantenimientosNotifications() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('cliente')
          .doc(_auth.currentUser?.uid)
          .collection('bienes')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Error al cargar las notificaciones'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final bienes = snapshot.data?.docs ?? [];
        int totalMantenimientos = 0;

        for (var bien in bienes) {
          final mantenimientos = bien.reference
              .collection('mantenimientos')
              .where('proximoMantenimiento',
                  isLessThan: Timestamp.fromDate(
                      DateTime.now().add(const Duration(days: 7))))
              .where('notificacionesActivas', isEqualTo: true)
              .snapshots();

          mantenimientos.listen((mantSnapshot) {
            totalMantenimientos += mantSnapshot.docs.length;
          });
        }

        if (totalMantenimientos > 0) {
          return _buildNotificationCard(
            icon: Icons.warning_amber_rounded,
            iconColor: Colors.orange,
            title: 'Mantenimientos Próximos',
            subtitle: 'Hay $totalMantenimientos mantenimientos próximos.',
            onTap: () {
              Navigator.of(context).pushNamed('/mantenimientos');
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildUsuariosPendientesNotifications() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('usuarios')
          .where('aprobado', isEqualTo: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final usuariosPendientes = snapshot.data!.docs.length;

        return usuariosPendientes > 0
            ? _buildNotificationCard(
                icon: Icons.person_outline,
                iconColor: Colors.blue,
                title: 'Usuarios Pendientes de Aprobación',
                subtitle: 'Hay $usuariosPendientes usuarios pendientes',
                onTap: () {
                  Navigator.of(context).pushNamed('/usuarios');
                },
              )
            : const SizedBox.shrink();
      },
    );
  }

  Widget _buildCuentasBloqueadasNotifications() {
    return StreamBuilder<QuerySnapshot>(
      stream: getAllLockedAccounts(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final cuentasBloqueadas = snapshot.data!.docs.length;

        return cuentasBloqueadas > 0
            ? _buildNotificationCard(
                icon: Icons.lock,
                iconColor: Colors.red,
                title: 'Cuentas Bloqueadas',
                subtitle:
                    'Hay $cuentasBloqueadas cuentas bloqueadas por intentos fallidos',
                onTap: () {
                  Navigator.of(context).pushNamed('/usuarios');
                },
              )
            : const SizedBox.shrink();
      },
    );
  }

  Widget _buildPresupuestosNuevosNotifications() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collectionGroup('presupuesto').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final presupuestosNuevos = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return !data.containsKey('aprovacion');
        }).toList();

        if (presupuestosNuevos.isNotEmpty) {
          return _buildNotificationCard(
            icon: Icons.new_releases_outlined,
            iconColor: Colors.green,
            title: 'Presupuestos Nuevos',
            subtitle: 'Hay ${presupuestosNuevos.length} presupuestos nuevos.',
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(
                context,
                '/presupuestos',
                arguments: {
                  'showAprovacionModal': true,
                  'presupuestosNuevos': presupuestosNuevos,
                },
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildServiciosTerminadosNotifications() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collectionGroup('presupuesto')
          .where('terminado', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final serviciosTerminados = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['terminado'] == true && !data.containsKey('facturado');
        }).length;

        return serviciosTerminados > 0
            ? _buildNotificationCard(
                icon: Icons.check_circle_outline,
                iconColor: Colors.teal,
                title: 'Servicios Terminados',
                subtitle: 'Hay $serviciosTerminados servicios terminados',
                onTap: () {
                  Navigator.of(context).pushNamed('/recibos');
                },
              )
            : const SizedBox.shrink();
      },
    );
  }

  Widget _buildFacturasNoEmitidasNotifications() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collectionGroup('factura')
          .where('facturado', isEqualTo: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final recibosNoEmitidos = snapshot.data!.docs.length;

        return recibosNoEmitidos > 0
            ? _buildNotificationCard(
                icon: Icons.receipt_long_outlined,
                iconColor: Theme.of(context).colorScheme.error,
                title: 'Recibos No Emitidos',
                subtitle: 'Hay $recibosNoEmitidos recibos sin emitir',
                onTap: () {
                  Navigator.of(context).pushNamed('/recibos');
                },
              )
            : const SizedBox.shrink();
      },
    );
  }

  Widget _buildNotificationCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
