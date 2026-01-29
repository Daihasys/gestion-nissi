import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/date_symbol_data_local.dart';

class CalendarioMantenimientos extends StatefulWidget {
  final String clientId;

  const CalendarioMantenimientos({
    super.key,
    required this.clientId,
  });

  @override
  State<CalendarioMantenimientos> createState() =>
      _CalendarioMantenimientosState();
}

class _CalendarioMantenimientosState extends State<CalendarioMantenimientos> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;
  Map<DateTime, List<dynamic>> _events = {};

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null);
    _focusedDay = DateTime.now();
    _selectedDay = DateTime.now();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final db = FirebaseFirestore.instance;
    Map<DateTime, List<dynamic>> events = {};

    try {
      if (widget.clientId == 'all') {
        final QuerySnapshot clientesSnapshot =
            await db.collection('cliente').get();

        for (var clientDoc in clientesSnapshot.docs) {
          final clientData = clientDoc.data() as Map<String, dynamic>;
          final clienteNombre = clientData['name'] as String?;

          final QuerySnapshot bienesSnapshot = await db
              .collection('cliente')
              .doc(clientDoc.id)
              .collection('bienes')
              .get();

          for (var bienDoc in bienesSnapshot.docs) {
            final bienData = bienDoc.data() as Map<String, dynamic>;
            final tipoBien = bienData['tipoBienNombre'] as String?;
            final descripcion = bienData['descripcion'] as String?;

            String bienNombre;
            if (tipoBien != null && tipoBien.isNotEmpty) {
              if (descripcion != null && descripcion.isNotEmpty) {
                bienNombre = '$tipoBien - $descripcion';
              } else {
                bienNombre = tipoBien;
              }
            } else if (descripcion != null && descripcion.isNotEmpty) {
              bienNombre = descripcion;
            } else {
              bienNombre = 'Bien sin nombre';
            }

            final QuerySnapshot mantenimientosSnapshot = await db
                .collection('cliente')
                .doc(clientDoc.id)
                .collection('bienes')
                .doc(bienDoc.id)
                .collection('mantenimientos')
                .get();

            for (var mantenimientoDoc in mantenimientosSnapshot.docs) {
              final data = mantenimientoDoc.data() as Map<String, dynamic>;

              if (data['proximoMantenimiento'] != null) {
                final proximoMantenimiento =
                    (data['proximoMantenimiento'] as Timestamp).toDate();
                final fecha = DateTime(
                  proximoMantenimiento.year,
                  proximoMantenimiento.month,
                  proximoMantenimiento.day,
                );

                if (events[fecha] == null) events[fecha] = [];

                final eventoNuevo = {
                  'tipo': data['tipo'] ?? 'Sin tipo',
                  'descripcion': data['descripcion'] ?? 'Sin descripción',
                  'proximoMantenimiento': data['proximoMantenimiento'],
                  'bienNombre': bienNombre,
                  'clienteNombre': clienteNombre ?? 'Cliente sin nombre',
                  'bienId': bienDoc.id,
                  'clienteId': clientDoc.id,
                };

                events[fecha]!.add(eventoNuevo);
              }
            }
          }
        }
      }

      setState(() {
        _events = events;
      });
    } catch (e) {
      throw Exception('Error al cargar eventos: $e');
    }
  }

  void _showEventDialog(BuildContext context, DateTime selectedDay) {
    final normalizedDay =
        DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
    final events = _events[normalizedDay] ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: ListTile(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  title: Text(
                    'Mantenimientos del\n${DateFormat('d MMMM yyyy', 'es_ES').format(selectedDay)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              // Contenido
              if (events.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_busy,
                          size: 64,
                          color:
                              Theme.of(context).primaryColor.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No hay mantenimientos\nprogramados para este día',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                Theme.of(context).primaryColor.withOpacity(0.7),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .secondary
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.build,
                              color: Theme.of(context).colorScheme.secondary,
                              size: 24,
                            ),
                          ),
                          title: Text(
                            event['tipo'] ?? 'Sin tipo',
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              Text(
                                event['descripcion'] ?? 'Sin descripción',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .primaryColor
                                      .withOpacity(0.8),
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .primaryColor
                                      .withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.inventory_2,
                                          size: 16,
                                          color: Theme.of(context)
                                              .primaryColor
                                              .withOpacity(0.6),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Bien: ${event['bienNombre']}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Theme.of(context)
                                                  .primaryColor
                                                  .withOpacity(0.6),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person,
                                          size: 16,
                                          color: Theme.of(context)
                                              .primaryColor
                                              .withOpacity(0.6),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Cliente: ${event['clienteNombre'] ?? 'Cliente directo'}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Theme.of(context)
                                                  .primaryColor
                                                  .withOpacity(0.6),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final secondaryColor = Theme.of(context).colorScheme.secondary;

    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    final lastDay = DateTime(now.year, now.month + 2, 0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TableCalendar(
        locale: 'es_ES',
        firstDay: firstDay,
        lastDay: lastDay,
        focusedDay: _focusedDay,
        calendarFormat: CalendarFormat.month,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        eventLoader: (day) {
          final normalizedDay = DateTime(day.year, day.month, day.day);
          return _events[normalizedDay] ?? [];
        },
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
          _showEventDialog(context, selectedDay);
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          leftChevronIcon:
              const Icon(Icons.chevron_left, color: Colors.white, size: 20),
          rightChevronIcon:
              const Icon(Icons.chevron_right, color: Colors.white, size: 20),
          headerPadding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(12),
            ),
          ),
        ),
        calendarStyle: CalendarStyle(
          markersMaxCount: 1,
          markerSize: 6,
          cellMargin: const EdgeInsets.all(0),
          cellPadding: const EdgeInsets.all(2),
          markerDecoration: BoxDecoration(
            color: secondaryColor,
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: primaryColor,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: primaryColor.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          weekendTextStyle: TextStyle(color: secondaryColor, fontSize: 13),
          outsideTextStyle:
              TextStyle(color: primaryColor.withOpacity(0.4), fontSize: 13),
          defaultTextStyle: TextStyle(color: primaryColor, fontSize: 13),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          weekendStyle: TextStyle(
            color: secondaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: primaryColor.withOpacity(0.1),
                width: 1,
              ),
            ),
          ),
        ),
        daysOfWeekHeight: 30,
        rowHeight: 35,
      ),
    );
  }
}
