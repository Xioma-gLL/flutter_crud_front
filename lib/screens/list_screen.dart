import 'package:crud_withnodejs/models/empresa.dart';
import 'package:crud_withnodejs/providers/empresa_provider.dart';
import 'package:crud_withnodejs/services/api_services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ListScreen extends StatefulWidget {
  const ListScreen({super.key});

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEmpresas();
    });
  }

  Future<void> _loadEmpresas() async {
    try {
      await context.read<EmpresaProvider>().load();
    } catch (e) {
      if (!mounted) return;
      _showError(_cleanError(e));
    }
  }

  Future<bool> _deleteEmpresa(Empresa empresa) async {
    if (empresa.id == null) return false;

    final provider = context.read<EmpresaProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmacion de Eliminacion'),
        content: Text('¿Estas seguro que deseas eliminar "${empresa.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return false;

    try {
      await provider.remove(empresa.id!);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Empresa eliminada'),
          backgroundColor: Colors.green,
        ),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      _showError(_cleanError(e));
      return false;
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  List<Empresa> _filteredEmpresas(List<Empresa> empresas) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return empresas;

    return empresas.where((empresa) {
      return empresa.nombre.toLowerCase().contains(query) ||
          empresa.ruc.toLowerCase().contains(query);
    }).toList();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    final empresaProvider = Provider.of<EmpresaProvider>(context);
    final empresas = _filteredEmpresas(empresaProvider.empresas);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Empresas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesion',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: SearchBar(
              leading: const Icon(Icons.search),
              hintText: 'Buscar por nombre o RUC',
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          if (empresaProvider.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadEmpresas,
              child: empresas.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.22,
                        ),
                        Center(
                          child: Text(
                            empresaProvider.empresas.isEmpty
                                ? 'No hay empresas registradas'
                                : 'Sin resultados para "$_searchQuery"',
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(10),
                      itemCount: empresas.length,
                      itemBuilder: (context, index) {
                        final empresa = empresas[index];
                        return Dismissible(
                          key: ValueKey('empresa-${empresa.id ?? empresa.ruc}'),
                          confirmDismiss: (_) => _deleteEmpresa(empresa),
                          background: _dismissBackground(Alignment.centerLeft),
                          secondaryBackground: _dismissBackground(
                            Alignment.centerRight,
                          ),
                          child: Card(
                            elevation: 2,
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ListTile(
                              title: Text(
                                empresa.nombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text('RUC: ${empresa.ruc}'),
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/detail',
                                arguments: empresa,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Editar',
                                    onPressed: () => Navigator.pushNamed(
                                      context,
                                      '/form',
                                      arguments: empresa,
                                    ),
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.indigo,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Eliminar',
                                    onPressed: empresa.id == null
                                        ? null
                                        : () => _deleteEmpresa(empresa),
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: empresaProvider.isLoading
            ? null
            : () => Navigator.pushNamed(context, '/form'),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _dismissBackground(Alignment alignment) {
    final isLeft = alignment == Alignment.centerLeft;

    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.shade700,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: isLeft
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: const [
          Icon(Icons.delete_outline, color: Colors.white),
          SizedBox(width: 8),
          Text('Eliminar', style: TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}
