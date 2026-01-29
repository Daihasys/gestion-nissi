// modal_widgets.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ModalConfig {
  static const modalShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  );

  static final searchDecoration = InputDecoration(
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey[300]!),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey[300]!),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.blue, width: 2),
    ),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
  );
}

class SelectionModalField<T> extends StatefulWidget {
  final String title;
  final String labelText;
  final String searchHint;
  final IconData icon;
  final List<T> items;
  final String? selectedId;
  final String Function(T) getItemId;
  final String Function(T) getItemTitle;
  final String? Function(T)? getItemSubtitle;
  final Function(String) onSelect;
  final bool isClientSelection;
  final bool isDisabled;
  final bool Function(T)? enableCondition;
  final bool showInitialValue;

  const SelectionModalField({
    super.key,
    required this.title,
    required this.labelText,
    required this.searchHint,
    required this.icon,
    required this.items,
    required this.selectedId,
    required this.getItemId,
    required this.getItemTitle,
    required this.onSelect,
    this.getItemSubtitle,
    this.isClientSelection = false,
    this.isDisabled = false,
    this.enableCondition,
    this.showInitialValue = false,
  });

  @override
  State<SelectionModalField<T>> createState() => _SelectionModalFieldState<T>();
}

class _SelectionModalFieldState<T> extends State<SelectionModalField<T>> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  late List<T> _filteredItems;

  @override
  void initState() {
    super.initState();
    _initializeFilteredItems();
    if (widget.showInitialValue && widget.selectedId != null) {
      final selectedItem = widget.items.firstWhere(
        (item) => widget.getItemId(item) == widget.selectedId,
        orElse: () => widget.items.first,
      );
      _controller.text = widget.getItemTitle(selectedItem);
    }
  }

  @override
  void didUpdateWidget(SelectionModalField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showInitialValue && widget.selectedId != oldWidget.selectedId) {
      if (widget.selectedId != null) {
        final selectedItem = widget.items.firstWhere(
          (item) => widget.getItemId(item) == widget.selectedId,
          orElse: () => widget.items.first,
        );
        _controller.text = widget.getItemTitle(selectedItem);
      } else {
        _controller.text = '';
      }
    }
    if (oldWidget.items != widget.items) {
      _initializeFilteredItems();
    }
  }

  void _initializeFilteredItems() {
    _filteredItems = List<T>.from(widget.items);
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List<T>.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          final title = widget.getItemTitle(item).toLowerCase();
          final subtitle =
              widget.getItemSubtitle?.call(item)?.toLowerCase() ?? '';
          final searchLower = query.toLowerCase();
          return title.contains(searchLower) || subtitle.contains(searchLower);
        }).toList();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      readOnly: true,
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (BuildContext context) {
            return StatefulBuilder(
              builder: (BuildContext context, StateSetter setModalState) {
                return Container(
                  height: MediaQuery.of(context).size.height * 0.7,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                          ),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back,
                                  color: Colors.white),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Flexible(
                              child: Text(
                                widget.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Container(
                          color: Colors.white,
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: TextField(
                                  controller: _searchController,
                                  decoration:
                                      ModalConfig.searchDecoration.copyWith(
                                    labelText: widget.searchHint,
                                    prefixIcon: Icon(
                                      Icons.search,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  onChanged: (value) {
                                    setModalState(() {
                                      _filterItems(value);
                                    });
                                  },
                                ),
                              ),
                              Expanded(
                                child: ListView.builder(
                                  itemCount: _filteredItems.length,
                                  itemBuilder: (context, index) {
                                    final item = _filteredItems[index];
                                    return Card(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 4,
                                      ),
                                      child: ListTile(
                                        enabled: widget.enableCondition != null
                                            ? widget.enableCondition!(item)
                                            : (!widget.isClientSelection ||
                                                widget.selectedId == null),
                                        leading: Icon(
                                          widget.icon,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                        title: Text(
                                          widget.getItemTitle(item),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        subtitle: widget.getItemSubtitle != null
                                            ? Text(
                                                widget.getItemSubtitle!(item) ??
                                                    '',
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                ),
                                              )
                                            : null,
                                        trailing: widget.selectedId ==
                                                widget.getItemId(item)
                                            ? Icon(
                                                Icons.check_circle,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              )
                                            : null,
                                        onTap: () {
                                          widget
                                              .onSelect(widget.getItemId(item));
                                          setState(() {
                                            _controller.text =
                                                widget.getItemTitle(item);
                                          });
                                          Navigator.pop(context);
                                        },
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
      decoration: ModalConfig.searchDecoration.copyWith(
        labelText: widget.labelText,
        prefixIcon: Icon(
          widget.icon,
          color: (!widget.isDisabled)
              ? Theme.of(context).colorScheme.primary
              : Colors.grey,
        ),
        suffixIcon: const Icon(Icons.arrow_drop_down),
      ),
    );
  }
}

// Uso para bienes:
Widget buildModalBienes(BuildContext context, List<Map<String, dynamic>> bienes,
    String? selectedBienId, Function(String) onSelect) {
  return SelectionModalField<Map<String, dynamic>>(
    title: 'Seleccionar Bien',
    labelText: 'Bien',
    searchHint: 'Buscar Bien',
    icon: Icons.home_work_outlined,
    items: bienes,
    selectedId: selectedBienId,
    getItemId: (bien) => bien['id'],
    getItemTitle: (bien) => bien['tipoBienNombre'],
    getItemSubtitle: (bien) => bien['serial'],
    onSelect: onSelect,
  );
}

// Uso para servicios:
Widget buildModalTipoServicios(
    BuildContext context,
    List<DocumentSnapshot> servicios,
    String? selectedServiceId,
    Function(String) onSelect) {
  return SelectionModalField<DocumentSnapshot>(
    title: 'Seleccionar Servicio',
    labelText: 'Servicio',
    searchHint: 'Buscar Servicio',
    icon: Icons.build_outlined,
    items: servicios,
    selectedId: selectedServiceId,
    getItemId: (servicio) => servicio.id,
    getItemTitle: (servicio) => servicio['nombre'],
    onSelect: onSelect,
  );
}

// 1. Modal de Agregar Servicio
Widget buildAddServiceModal(
  BuildContext context,
  String? selectedBienId,
  String? selectedServiceId,
  List<Map<String, dynamic>> bienes,
  List<DocumentSnapshot> tiposServicios,
  TextEditingController priceController,
  TextEditingController descriptionController,
  Function(String?) onBienChanged,
  Function(String?) onServiceChanged,
  VoidCallback onAdd,
) {
  return Container(
    padding: EdgeInsets.only(
      bottom: MediaQuery.of(context).viewInsets.bottom,
    ),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const Text(
                'Agregar Servicio',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectionModalField<Map<String, dynamic>>(
                    title: 'Seleccionar Bien',
                    labelText: 'Bien',
                    searchHint: 'Buscar Bien',
                    icon: Icons.home_work_outlined,
                    items: bienes,
                    selectedId: selectedBienId,
                    getItemId: (bien) => bien['id'],
                    getItemTitle: (bien) => bien['tipoBienNombre'],
                    getItemSubtitle: (bien) => bien['serial'],
                    onSelect: onBienChanged,
                  ),
                  const SizedBox(height: 16),
                  SelectionModalField<DocumentSnapshot>(
                    title: 'Seleccionar Servicio',
                    labelText: 'Servicio',
                    searchHint: 'Buscar Servicio',
                    icon: Icons.build_outlined,
                    items: tiposServicios,
                    selectedId: selectedServiceId,
                    getItemId: (servicio) => servicio.id,
                    getItemTitle: (servicio) => servicio['nombre'],
                    onSelect: onServiceChanged,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: ModalConfig.searchDecoration.copyWith(
                      labelText: 'Descripción',
                      prefixIcon: Icon(Icons.description,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: ModalConfig.searchDecoration.copyWith(
                      labelText: 'Precio',
                      prefixIcon: Icon(Icons.currency_exchange,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: FloatingActionButton(
                        heroTag: 'agregarServicioModal',
                        onPressed: onAdd,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add, color: Colors.white),
                            Text(
                              'Agregar',
                              style:
                                  TextStyle(fontSize: 10, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

// 2. Modal de Agregar Extra
Widget buildAddExtraModal(
  BuildContext context,
  TextEditingController nameController,
  TextEditingController priceController,
  Function() onAdd,
) {
  return Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15),
              topRight: Radius.circular(15),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const Flexible(
                child: Text(
                  'Añadir Extra',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: ModalConfig.searchDecoration.copyWith(
                  labelText: 'Descripción',
                  prefixIcon: Icon(Icons.description,
                      color: Theme.of(context).colorScheme.primary),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: ModalConfig.searchDecoration.copyWith(
                  labelText: 'Precio',
                  prefixIcon: Icon(Icons.currency_exchange,
                      color: Theme.of(context).colorScheme.primary),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: FloatingActionButton(
                    heroTag: 'agregarExtraModal',
                    onPressed: () {
                      onAdd();
                      Navigator.pop(context);
                    },
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.add, color: Colors.white),
                        Text(
                          'Agregar',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class CustomModalSheet extends StatelessWidget {
  final Widget child;
  final String title;

  const CustomModalSheet({
    required this.child,
    required this.title,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (_, controller) => Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    height: 4,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

// Agregar esta función junto a los otros buildModal...
Widget buildModalClientes(
  BuildContext context,
  List<DocumentSnapshot> clientes,
  String? selectedClientId,
  Function(String) onSelect,
  bool isDisabled, {
  bool Function(DocumentSnapshot)? enableCondition,
}) {
  return SelectionModalField<DocumentSnapshot>(
    title: 'Seleccionar Cliente',
    labelText: 'Cliente',
    searchHint: 'Buscar Cliente',
    icon: Icons.person_outline,
    items: clientes,
    selectedId: selectedClientId,
    getItemId: (cliente) => cliente.id,
    getItemTitle: (cliente) => cliente['name'],
    getItemSubtitle: (cliente) => cliente['id'],
    onSelect: onSelect,
    isClientSelection: true,
    isDisabled: isDisabled,
    enableCondition: enableCondition,
  );
}

// Agregar esta nueva función después de buildModalClientes
void showClientesDirectModal(
  BuildContext context,
  List<DocumentSnapshot> clientes,
  String? selectedClientId,
  Function(String) onSelect,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: ModalConfig.modalShape,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          final TextEditingController searchController =
              TextEditingController();
          List<DocumentSnapshot> filteredClientes = List.from(clientes);

          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Flexible(
                        child: Text(
                          'Seleccionar Cliente',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: searchController,
                    decoration: ModalConfig.searchDecoration.copyWith(
                      labelText: 'Buscar Cliente',
                      prefixIcon: Icon(
                        Icons.search,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    onChanged: (value) {
                      setModalState(() {
                        filteredClientes = clientes.where((cliente) {
                          final name = cliente['name'].toString().toLowerCase();
                          final id = cliente['id'].toString().toLowerCase();
                          final searchLower = value.toLowerCase();
                          return name.contains(searchLower) ||
                              id.contains(searchLower);
                        }).toList();
                      });
                    },
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredClientes.length,
                    itemBuilder: (context, index) {
                      final cliente = filteredClientes[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.person_outline,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(
                            cliente['name'],
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            cliente['id'],
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          trailing: selectedClientId == cliente.id
                              ? Icon(
                                  Icons.check_circle,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: () {
                            onSelect(cliente.id);
                            Navigator.pop(context);
                          },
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
    },
  );
}
