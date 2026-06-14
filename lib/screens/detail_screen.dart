import 'package:crud_withnodejs/models/empleado.dart';
import 'package:crud_withnodejs/models/empresa.dart';
import 'package:crud_withnodejs/services/api_services.dart';
import 'package:flutter/material.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Empresa? _empresa;
  List<Empleado> _empleados = [];
  bool _initialized = false;
  bool _isLoading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Empresa) {
      _empresa = args;
      _loadEmpleados();
    }

    _initialized = true;
  }

  Future<void> _loadEmpleados() async {
    final empresaId = _empresa?.id;
    if (empresaId == null) return;

    setState(() => _isLoading = true);

    try {
      final empleados = await ApiService.getEmpleados(empresaId);
      if (!mounted) return;
      setState(() => _empleados = empleados);
    } catch (e) {
      if (!mounted) return;
      _showError(_cleanError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showAddEmpleadoDialog() async {
    final empresaId = _empresa?.id;
    if (empresaId == null) return;

    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController();
    final cargoController = TextEditingController();
    final emailController = TextEditingController();
    final telefonoController = TextEditingController();

    final nuevo = await showDialog<Empleado>(
      context: context,
      builder: (dialogContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> saveEmpleado() async {
              if (!formKey.currentState!.validate()) return;

              setDialogState(() => isSaving = true);

              try {
                final empleado = await ApiService.createEmpleado(
                  empresaId,
                  Empleado(
                    nombre: nombreController.text.trim(),
                    cargo: _emptyToNull(cargoController.text),
                    email: _emptyToNull(emailController.text),
                    telefono: _emptyToNull(telefonoController.text),
                    empresaId: empresaId,
                  ),
                );

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext, empleado);
              } catch (e) {
                if (mounted) _showError(_cleanError(e));
                if (dialogContext.mounted) {
                  setDialogState(() => isSaving = false);
                }
              }
            }

            return AlertDialog(
              title: const Text('Nuevo empleado'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nombreController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa el nombre';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: cargoController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Cargo',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (email.isNotEmpty && !email.contains('@')) {
                            return 'Email invalido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: telefonoController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) =>
                            isSaving ? null : saveEmpleado(),
                        decoration: const InputDecoration(
                          labelText: 'Telefono',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: isSaving ? null : saveEmpleado,
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    nombreController.dispose();
    cargoController.dispose();
    emailController.dispose();
    telefonoController.dispose();

    if (nuevo == null || !mounted) return;
    setState(() => _empleados.add(nuevo));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Empleado registrado'),
        backgroundColor: Colors.green,
      ),
    );
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  String _initial(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final empresa = _empresa;

    if (empresa == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle de la Empresa')),
        body: const Center(child: Text('Empresa no encontrada')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de la Empresa')),
      body: RefreshIndicator(
        onRefresh: _loadEmpleados,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      empresa.nombre,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(label: 'RUC', value: empresa.ruc),
                    _InfoRow(
                      label: 'Direccion',
                      value: empresa.direccion ?? 'Sin direccion',
                    ),
                    _InfoRow(
                      label: 'Rubro',
                      value: empresa.rubro ?? 'Sin rubro',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Empleados',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text('${_empleados.length} registrados'),
              ],
            ),
            const SizedBox(height: 10),
            if (_isLoading) const LinearProgressIndicator(),
            if (!_isLoading && _empleados.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: Text('Aun no hay empleados')),
              ),
            if (!_isLoading)
              ..._empleados.map(
                (empleado) => Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(_initial(empleado.nombre)),
                    ),
                    title: Text(empleado.nombre),
                    subtitle: Text(
                      [
                        if (empleado.cargo != null) empleado.cargo,
                        if (empleado.email != null) empleado.email,
                        if (empleado.telefono != null) empleado.telefono,
                      ].whereType<String>().join(' - '),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddEmpleadoDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Empleado'),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
