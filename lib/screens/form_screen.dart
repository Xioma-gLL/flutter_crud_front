import 'package:crud_withnodejs/models/empresa.dart';
import 'package:crud_withnodejs/providers/empresa_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class FormScreen extends StatefulWidget {
  const FormScreen({super.key});

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _rucController = TextEditingController();
  final _direccionController = TextEditingController();
  final _rubroController = TextEditingController();

  Empresa? _empresa;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Empresa) {
      _empresa = args;
      _nombreController.text = args.nombre;
      _rucController.text = args.ruc;
      _direccionController.text = args.direccion ?? '';
      _rubroController.text = args.rubro ?? '';
    }

    _initialized = true;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _rucController.dispose();
    _direccionController.dispose();
    _rubroController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<EmpresaProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final empresa = Empresa(
      id: _empresa?.id,
      nombre: _nombreController.text.trim(),
      ruc: _rucController.text.trim(),
      direccion: _emptyToNull(_direccionController.text),
      rubro: _emptyToNull(_rubroController.text),
      esactivo: _empresa?.esactivo ?? true,
    );

    try {
      if (_empresa?.id == null) {
        await provider.add(empresa);
      } else {
        await provider.update(_empresa!.id!, empresa);
      }

      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _empresa == null ? 'Empresa creada' : 'Empresa actualizada',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(_cleanError(e)), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_empresa == null ? 'Nueva Empresa' : 'Editar Empresa'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nombreController,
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
            const SizedBox(height: 15),
            TextFormField(
              controller: _rucController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'RUC',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingresa el RUC';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),
            TextFormField(
              controller: _direccionController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Direccion',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextFormField(
              controller: _rubroController,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _isSaving ? null : _save(),
              decoration: const InputDecoration(
                labelText: 'Rubro',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
