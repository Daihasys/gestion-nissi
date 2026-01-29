import 'package:flutter/material.dart';

class EditTipoServicio extends StatelessWidget {
  final Map<String, dynamic> tipoServicio;
  final Function(Map<String, dynamic>) onSave;

  const EditTipoServicio({
    super.key,
    required this.tipoServicio,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final TextEditingController nombreController =
        TextEditingController(text: tipoServicio['nombre']);

    return AlertDialog(
      title: Center(
        child: Text(
          'Editar Tipo de Servicio',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
      content: TextField(
        controller: nombreController,
        decoration: InputDecoration(
          labelText: 'Nombre',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding:
              EdgeInsets.symmetric(vertical: 10.0, horizontal: 10.0),
          labelStyle: TextStyle(color: Theme.of(context).colorScheme.secondary),
        ),
      ),
      actions: [
        Column(
          children: [
            IconButton(
              onPressed: () {
                onSave({
                  'nombre': nombreController.text,
                  'uid': tipoServicio['uid'],
                });
                Navigator.pop(context);
              },
              icon: const Icon(Icons.save, color: Colors.green),
              iconSize: 30,
            ),
            const Text('Guardar'),
          ],
        ),
        Column(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, color: Colors.red),
              iconSize: 30,
            ),
            const Text('Cancelar'),
          ],
        ),
      ],
    );
  }
}
