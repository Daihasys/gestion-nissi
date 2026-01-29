import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:csv/csv.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  BackupPageState createState() => BackupPageState();
}

class BackupPageState extends State<BackupPage> {
  bool _isLoading = false;
  String _status = '';
  List<File> _availableBackupFiles = [];
  Map<String, bool> _selectedFiles = {};
  Directory? _backupDirectory;

  // Definición de colecciones y sus nombres amigables
  final Map<String, String> _collectionDisplayNames = {
    'cliente': 'Clientes',
    'cliente/bienes': 'Bienes de Clientes',
    'cliente/bienes/mantenimientos': 'Mantenimientos de Bienes',
    'cliente/factura': 'Facturas',
    'cliente/presupuesto': 'Presupuestos',
    'informes': 'Informes de Servicio',
    'localidad': 'Localidades',
    'tipo_bien': 'Tipos de Bienes',
    'tipo_servicio': 'Tipos de Servicios',
    'usuarios': 'Usuarios',
  };

  // Mapa para controlar qué colecciones están seleccionadas
  late final Map<String, bool> _selectedCollections = Map.fromEntries(
      _collectionDisplayNames.keys.map((key) => MapEntry(key, false)));

  @override
  void initState() {
    super.initState();
    _initializeBackupDirectory();
  }

  Future<void> _initializeBackupDirectory() async {
    if (Platform.isAndroid) {
      _backupDirectory = Directory('/storage/emulated/0/Servicios_Nissi');
    } else if (Platform.isIOS) {
      final appDir = await getApplicationDocumentsDirectory();
      _backupDirectory = Directory('${appDir.path}/Servicios_Nissi');
    }
    _loadAvailableBackups();
  }

  Future<void> _loadAvailableBackups() async {
    if (_backupDirectory == null || !await _backupDirectory!.exists()) {
      setState(() {
        _status = 'No se encontró el directorio de respaldos';
      });
      return;
    }

    try {
      final files = _backupDirectory!
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.csv'))
          .toList();

      setState(() {
        _availableBackupFiles = files;
        _selectedFiles = {
          for (var file in files) file.path: false,
        };
      });
    } catch (e) {
      setState(() {
        _status = 'Error al cargar los archivos de respaldo: $e';
      });
    }
  }

  String _getFileDisplayName(String filePath) {
    final fileName = filePath.split('/').last;
    final collectionName = fileName.replaceAll('.csv', '');

    // Mapeo de nombres técnicos a nombres amigables
    final Map<String, String> displayNames = {
      'localidades': 'Localidades',
      'tiposBienes': 'Tipos de Bienes',
      'tiposServicios': 'Tipos de Servicios',
    };

    return displayNames[collectionName] ?? collectionName;
  }

  String _getBackupFolderName(String filePath) {
    final parts = filePath.split('/');
    return parts[
        parts.length - 2]; // Obtiene el nombre de la carpeta del backup
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Respaldo de Datos',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24.0,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        leading: BackButton(
          color: Colors.white,
          onPressed: () => Navigator.pop(context, true),
        ),
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(
              tabs: const [
                Tab(text: 'Realizar Respaldo'),
                Tab(text: 'Restaurar Respaldo'),
              ],
              labelColor: Theme.of(context).colorScheme.primary,
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildBackupTab(),
                  _buildRestoreTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Seleccione las colecciones a respaldar:',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            child: CheckboxListTile(
              title: const Text(
                'Seleccionar todos',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              value: _selectedCollections.values.every((value) => value),
              onChanged: _isLoading
                  ? null
                  : (bool? value) {
                      setState(() {
                        _selectedCollections
                            .updateAll((key, _) => value ?? false);
                      });
                    },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Card(
              elevation: 4,
              child: ListView(
                children: _selectedCollections.entries.map((entry) {
                  return CheckboxListTile(
                    title: Text(_getCollectionDisplayName(entry.key)),
                    value: entry.value,
                    onChanged: _isLoading
                        ? null
                        : (bool? value) {
                            setState(() {
                              _selectedCollections[entry.key] = value ?? false;
                            });
                          },
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const CircularProgressIndicator()
          else
            ElevatedButton.icon(
              icon: const Icon(Icons.backup),
              label: const Text('Realizar Respaldo'),
              onPressed: _realizarBackup,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(20),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRestoreTab() {
    // Agrupar archivos por carpeta de backup
    Map<String, List<File>> filesByBackup = {};
    for (var file in _availableBackupFiles) {
      final backupFolder = _getBackupFolderName(file.path);
      filesByBackup.putIfAbsent(backupFolder, () => []).add(file);
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Archivos disponibles:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadAvailableBackups,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Card(
              elevation: 4,
              child: ListView.builder(
                itemCount: filesByBackup.length,
                itemBuilder: (context, index) {
                  final backupFolder = filesByBackup.keys.elementAt(index);
                  final files = filesByBackup[backupFolder]!;

                  return ExpansionTile(
                    title: Text(backupFolder),
                    children: files.map((file) {
                      return CheckboxListTile(
                        title: Text(_getFileDisplayName(file.path)),
                        value: _selectedFiles[file.path],
                        onChanged: _isLoading
                            ? null
                            : (bool? value) {
                                setState(() {
                                  _selectedFiles[file.path] = value ?? false;
                                });
                              },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const CircularProgressIndicator()
          else
            ElevatedButton.icon(
              icon: const Icon(Icons.restore),
              label: const Text('Restaurar Seleccionados'),
              onPressed: () {
                if (_selectedFiles.values.contains(true)) {
                  _restaurarBackupSeleccionado();
                } else {
                  setState(() {
                    _status = 'Por favor, seleccione al menos un archivo';
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(20),
              ),
            ),
          if (_status.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _restaurarBackupSeleccionado() async {
    setState(() {
      _isLoading = true;
      _status = 'Iniciando restauración...';
    });

    try {
      Map<String, dynamic> backupData = {};

      // Procesar solo los archivos seleccionados
      for (var filePath
          in _selectedFiles.entries.where((e) => e.value).map((e) => e.key)) {
        final file = File(filePath);
        final collectionName = filePath.split('/').last.replaceAll('.csv', '');

        String csvData = await file.readAsString();
        List<List<dynamic>> rows = const CsvToListConverter().convert(csvData);

        if (rows.isNotEmpty) {
          List<String> headers = rows.first.map((e) => e.toString()).toList();
          backupData[collectionName] = [];

          for (var row in rows.skip(1)) {
            Map<String, dynamic> docData = {};
            for (var i = 1; i < headers.length; i++) {
              docData[headers[i]] = row[i];
            }
            backupData[collectionName].add({
              'id': row[0],
              'data': docData,
            });
          }
        }
      }

      await _restaurarDatos(backupData);
      setState(() {
        _status = 'Restauración completada con éxito';
      });
    } catch (e) {
      setState(() {
        _status = 'Error durante la restauración: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<Map<String, dynamic>> _exportarDatos(List<String> collections) async {
    Map<String, dynamic> backupData = {};
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    for (String collection in collections) {
      setState(() {
        _status = 'Exportando ${_collectionDisplayNames[collection]}...';
      });

      if (collection.contains('/')) {
        // Manejar subcolecciones
        final parts = collection.split('/');
        final parentCollection = parts[0];
        final subcollection = parts[1];

        // Obtener todos los documentos padre
        QuerySnapshot parentDocs =
            await firestore.collection(parentCollection).get();

        for (var parentDoc in parentDocs.docs) {
          if (parts.length == 2) {
            // Una nivel de subcolección
            QuerySnapshot subDocs =
                await parentDoc.reference.collection(subcollection).get();
            if (!backupData.containsKey(collection)) {
              backupData[collection] = [];
            }
            backupData[collection].addAll(subDocs.docs.map((doc) => {
                  'parentId': parentDoc.id,
                  'id': doc.id,
                  'data':
                      _processDocumentData(doc.data() as Map<String, dynamic>),
                }));
          } else {
            // Dos niveles de subcolección
            QuerySnapshot middleDocs =
                await parentDoc.reference.collection(parts[1]).get();
            for (var middleDoc in middleDocs.docs) {
              QuerySnapshot subDocs =
                  await middleDoc.reference.collection(parts[2]).get();
              if (!backupData.containsKey(collection)) {
                backupData[collection] = [];
              }
              backupData[collection].addAll(subDocs.docs.map((doc) => {
                    'parentId': parentDoc.id,
                    'middleId': middleDoc.id,
                    'id': doc.id,
                    'data': _processDocumentData(
                        doc.data() as Map<String, dynamic>),
                  }));
            }
          }
        }
      } else {
        // Colecciones principales
        QuerySnapshot querySnapshot =
            await firestore.collection(collection).get();
        backupData[collection] = querySnapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  'data':
                      _processDocumentData(doc.data() as Map<String, dynamic>),
                })
            .toList();
      }
    }

    return backupData;
  }

  Map<String, dynamic> _processDocumentData(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (value is Timestamp) {
        return MapEntry(key, value.toDate().toIso8601String());
      } else if (value is GeoPoint) {
        return MapEntry(key, {
          'latitude': value.latitude,
          'longitude': value.longitude,
        });
      } else if (value is List) {
        return MapEntry(
            key,
            value.map((item) {
              if (item is Map) {
                return _processDocumentData(Map<String, dynamic>.from(item));
              }
              return item;
            }).toList());
      } else if (value is Map) {
        return MapEntry(
            key, _processDocumentData(Map<String, dynamic>.from(value)));
      }
      return MapEntry(key, value);
    });
  }

  Future<void> _restaurarDatos(Map<String, dynamic> backupData) async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    int totalDocs = 0;
    int restaurados = 0;

    // Calcular total de documentos
    for (var collection in backupData.values) {
      totalDocs += (collection as List).length;
    }

    for (String collection in backupData.keys) {
      setState(() {
        _status = 'Restaurando ${_collectionDisplayNames[collection]}...';
      });

      if (collection.contains('/')) {
        // Restaurar subcolecciones
        final parts = collection.split('/');
        for (var doc in backupData[collection]) {
          if (parts.length == 2) {
            await firestore
                .collection(parts[0])
                .doc(doc['parentId'])
                .collection(parts[1])
                .doc(doc['id'])
                .set(_restoreDocumentData(doc['data']));
          } else {
            await firestore
                .collection(parts[0])
                .doc(doc['parentId'])
                .collection(parts[1])
                .doc(doc['middleId'])
                .collection(parts[2])
                .doc(doc['id'])
                .set(_restoreDocumentData(doc['data']));
          }
          restaurados++;
          setState(() {
            _status =
                'Restaurando... ${(restaurados / totalDocs * 100).toStringAsFixed(1)}%';
          });
        }
      } else {
        // Restaurar colecciones principales
        List<dynamic> documents = backupData[collection];
        for (var doc in documents) {
          await firestore
              .collection(collection)
              .doc(doc['id'])
              .set(_restoreDocumentData(doc['data']));
          restaurados++;
          setState(() {
            _status =
                'Restaurando... ${(restaurados / totalDocs * 100).toStringAsFixed(1)}%';
          });
        }
      }
    }
  }

  Map<String, dynamic> _restoreDocumentData(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (value is String && value.contains('T')) {
        try {
          return MapEntry(key, Timestamp.fromDate(DateTime.parse(value)));
        } catch (e) {
          return MapEntry(key, value);
        }
      } else if (value is Map && value.containsKey('latitude')) {
        return MapEntry(key, GeoPoint(value['latitude'], value['longitude']));
      } else if (value is List) {
        return MapEntry(
            key,
            value.map((item) {
              if (item is Map) {
                return _restoreDocumentData(Map<String, dynamic>.from(item));
              }
              return item;
            }).toList());
      } else if (value is Map) {
        return MapEntry(
            key, _restoreDocumentData(Map<String, dynamic>.from(value)));
      }
      return MapEntry(key, value);
    });
  }

  // Añadir este método para obtener el nombre amigable de la colección
  String _getCollectionDisplayName(String collectionKey) {
    return _collectionDisplayNames[collectionKey] ?? collectionKey;
  }

  // Añadir el método para realizar el backup
  Future<void> _realizarBackup() async {
    if (!_selectedCollections.values.contains(true)) {
      setState(() {
        _status = 'Por favor, seleccione al menos una colección';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Iniciando respaldo...';
    });

    try {
      if (await _requestStoragePermission()) {
        // Obtener las colecciones seleccionadas
        final selectedCollections = _selectedCollections.entries
            .where((e) => e.value)
            .map((e) => e.key)
            .toList();

        // Exportar datos
        final backupData = await _exportarDatos(selectedCollections);

        // Crear directorio de backup con timestamp
        final timestamp =
            DateTime.now().toString().replaceAll(RegExp(r'[^\w]'), '_');
        final backupDir =
            Directory('${_backupDirectory!.path}/backup_$timestamp');
        if (!await backupDir.exists()) {
          await backupDir.create(recursive: true);
        }

        // Guardar cada colección en un archivo CSV separado
        for (String collection in backupData.keys) {
          setState(() {
            _status = 'Guardando ${_collectionDisplayNames[collection]}...';
          });

          List<List<dynamic>> rows = [];
          List<dynamic> documents = backupData[collection];

          if (documents.isNotEmpty) {
            // Crear encabezados
            var firstDoc = documents.first;
            List<String> headers = ['id'];
            if (collection.contains('/')) {
              headers.add('parentId');
              if (collection.split('/').length > 2) {
                headers.add('middleId');
              }
            }
            headers.addAll((firstDoc['data'] as Map<String, dynamic>).keys);
            rows.add(headers);

            // Añadir datos
            for (var doc in documents) {
              List<dynamic> row = [doc['id']];
              if (collection.contains('/')) {
                row.add(doc['parentId']);
                if (collection.split('/').length > 2) {
                  row.add(doc['middleId']);
                }
              }
              row.addAll((doc['data'] as Map<String, dynamic>).values);
              rows.add(row);
            }

            String csv = const ListToCsvConverter().convert(rows);
            final file = File(
                '${backupDir.path}/${collection.replaceAll('/', '_')}.csv');
            await file.writeAsString(csv);
          }
        }

        setState(() {
          _status = 'Respaldo completado con éxito';
        });
      } else {
        setState(() {
          _status = 'Permiso de almacenamiento denegado';
        });
      }
    } catch (e) {
      setState(() {
        _status = 'Error durante el respaldo: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Añadir el método para solicitar permisos
  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.status;
      if (!status.isGranted) {
        final result = await Permission.storage.request();
        return result.isGranted;
      }
      return true;
    }
    return true; // En iOS no necesitamos este permiso específico
  }
}
