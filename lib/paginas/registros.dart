import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:servicios_nissi/paginas/registros/auditoria_page.dart';
import 'package:servicios_nissi/paginas/registros/error_log_page.dart';

class RegistrosPage extends StatefulWidget {
  const RegistrosPage({super.key});

  @override
  RegistrosPageState createState() => RegistrosPageState();
}

class RegistrosPageState extends State<RegistrosPage> {
  int _userLevel = 1;

  @override
  void initState() {
    super.initState();
    _getUserLevel();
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

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, true);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Registros',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 24.0,
            ),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          leading: BackButton(
            color: Colors.white,
            onPressed: () {
              Navigator.pop(context, true);
            },
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: GridView.count(
            crossAxisCount:
                MediaQuery.of(context).orientation == Orientation.portrait
                    ? 2
                    : 3,
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            children: [
              _buildGridItem(
                context,
                icon: Icons.location_on,
                label: 'Localidades',
                route: '/localidad',
                secondaryIcon: Icons.map,
              ),
              _buildGridItem(
                context,
                icon: Image.asset(
                  'assets/icon_bienes.png',
                  width: 50,
                  height: 50,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                label: 'Tipos de Bienes',
                route: '/tipoBien',
              ),
              _buildGridItem(
                context,
                icon: Icons.build,
                label: 'Tipos de Servicios',
                route: '/addTipoServicio',
              ),
              if (_userLevel == 3)
                _buildGridItem(
                  context,
                  icon: Icons.backup,
                  label: 'Respaldo de Datos',
                  route: '/backup',
                ),
              if (_userLevel == 3)
                _buildGridItem(
                  context,
                  icon: Icons.history,
                  label: 'Auditoría',
                  navigateTo: const AuditoriaPage(),
                ),
              if (_userLevel == 3)
                _buildGridItem(
                  context,
                  icon: Icons.bug_report,
                  label: 'Log de Errores',
                  navigateTo: const ErrorLogPage(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridItem(
    BuildContext context, {
    required dynamic icon,
    required String label,
    String? route,
    Widget? navigateTo,
    IconData? secondaryIcon,
  }) {
    return InkWell(
      onTap: () async {
        if (navigateTo != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => navigateTo),
          );
        } else if (route != null) {
          final result = await Navigator.pushNamed(context, route);
          if (result != null && result is bool && result) {
            setState(() {});
          }
        }
      },
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (secondaryIcon != null)
              Stack(
                alignment: Alignment.center,
                children: [
                  Icon(secondaryIcon,
                      size: 50, color: Theme.of(context).colorScheme.secondary),
                  icon is IconData
                      ? Icon(icon,
                          size: 30,
                          color: Theme.of(context).colorScheme.primary)
                      : icon,
                ],
              )
            else
              icon is IconData
                  ? Icon(icon,
                      size: 50, color: Theme.of(context).colorScheme.secondary)
                  : icon,
            const SizedBox(height: 8.0),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
