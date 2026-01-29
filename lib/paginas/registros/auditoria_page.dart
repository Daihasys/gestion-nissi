import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../servicios_fb/fb_auditoria.dart';

class AuditoriaPage extends StatefulWidget {
  const AuditoriaPage({super.key});

  @override
  _AuditoriaPageState createState() => _AuditoriaPageState();
}

class _AuditoriaPageState extends State<AuditoriaPage> {
  final FbAuditoria _auditoriaService = FbAuditoria();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registros de Auditoría'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _auditoriaService.getAuditLogs(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al cargar los registros.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('No hay registros de auditoría.'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;

              final timestamp = data['timestamp'] as Timestamp?;
              final date = timestamp?.toDate();
              final formattedDate = date != null
                  ? DateFormat('dd/MM/yyyy, hh:mm a').format(date)
                  : 'Fecha no disponible';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: ListTile(
                  title: Text(
                    '${data['userName'] ?? 'Usuario desconocido'} - ${data['action'] ?? 'Acción desconocida'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Módulo: ${data['module'] ?? 'N/A'} | $formattedDate',
                  ),
                  onTap: () {
                    // Mostrar más detalles si es necesario
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Detalles del Registro'),
                        content: SingleChildScrollView(
                          child: Text(data['details']?.toString() ?? 'No hay detalles adicionales.'),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cerrar'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
