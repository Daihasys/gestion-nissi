import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../servicios_fb/fb_error_logs.dart';

class ErrorLogPage extends StatefulWidget {
  const ErrorLogPage({super.key});

  @override
  _ErrorLogPageState createState() => _ErrorLogPageState();
}

class _ErrorLogPageState extends State<ErrorLogPage> {
  final FbErrorLogs _errorLogsService = FbErrorLogs();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registros de Errores'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _errorLogsService.getErrorLogs(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al cargar los registros de errores.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('No hay registros de errores.'));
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
                    '${data['errorType'] ?? 'Error desconocido'}: ${data['errorMessage'] ?? 'Sin mensaje'}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
                  ),
                  subtitle: Text(
                    'Usuario: ${data['userName'] ?? 'N/A'} | Contexto: ${data['context'] ?? 'N/A'} | $formattedDate',
                  ),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Detalles del Error'),
                        content: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tipo: ${data['errorType'] ?? 'N/A'}'),
                              Text('Mensaje: ${data['errorMessage'] ?? 'N/A'}'),
                              Text('Usuario: ${data['userName'] ?? 'N/A'} (ID: ${data['userId'] ?? 'N/A'})'),
                              Text('Contexto: ${data['context'] ?? 'N/A'}'),
                              Text('Fecha: $formattedDate'),
                              if (data['stackTrace'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text('Stack Trace:\n${data['stackTrace']}'),
                                ),
                            ],
                          ),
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
