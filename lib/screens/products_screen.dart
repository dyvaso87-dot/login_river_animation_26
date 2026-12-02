import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:login_river_animation_26/screens/settings_screen.dart';
import 'login_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String get baseUrl {
  const env = String.fromEnvironment('htpp://localhost:8090');
  if (env.isNotEmpty) return env;

  final uri = Uri.base;
  if (uri.port == 8090 || uri.host.endsWith('ngrok-free.dev')) {
    return uri.origin;
  }
  return 'http://localhost:8090';
}

  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _allProducts = [];
  String _searchQuery = '';
  String _selectedCategory = 'Todas';
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await http.get(Uri.parse('$baseUrl/api/libros'));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          setState(() {
            _allProducts = decoded;
            _isLoading = false;
          });
          return;
        }
        throw Exception('La respuesta no es una lista de libros');
      } else {
        throw Exception('Error al cargar libros: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  List<String> get _categories {
    final set = <String>{'Todas'};
    for (final raw in _allProducts) {
      if (raw is Map<String, dynamic>) {
        final catMap = raw['categoria'] as Map<String, dynamic>?;
        final catName = (catMap?['nombre'] ?? '').toString().trim();
        if (catName.isNotEmpty) {
          set.add(catName);
        }
      }
    }
    return set.toList();
  }

  List<dynamic> get _filteredProducts {
    return _allProducts.where((raw) {
      if (raw is! Map<String, dynamic>) return false;
      final titulo = (raw['titulo'] ?? '').toString().toLowerCase();
      final autorMap = raw['autor'] as Map<String, dynamic>?;
      final autor = (autorMap?['nombre'] ?? '').toString().toLowerCase();
      final catMap = raw['categoria'] as Map<String, dynamic>?;
      final categoria = (catMap?['nombre'] ?? '').toString();

      final matchesCategory =
          _selectedCategory == 'Todas' || categoria == _selectedCategory;

      final query = _searchQuery.trim().toLowerCase();
      final matchesQuery =
          query.isEmpty || titulo.contains(query) || autor.contains(query);

      return matchesCategory && matchesQuery;
    }).toList();
  }

  Map<String, dynamic> _buildPayload({
    int id = 0,
    required String titulo,
    required String isbn,
    required int anioPublicacion,
    required int stockTotal,
    required int stockDisponible,
    required String imageUrl,
    required int autorId,
    required int categoriaId,
  }) {
    return {
      'id': id,
      'titulo': titulo,
      'isbn': isbn,
      'anioPublicacion': anioPublicacion,
      'stockTotal': stockTotal,
      'stockDisponible': stockDisponible,
      'autor': {'id': autorId},
      'categoria': {'id': categoriaId},
      'imageUrl': imageUrl,
    };
  }

  Future<void> _createProduct(Map<String, dynamic> payload) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/libros'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear (${response.statusCode}): ${response.body}');
    }
    await _loadProducts();
  }

  Future<void> _updateProduct(int id, Map<String, dynamic> payload) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/libros/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar (${response.statusCode}): ${response.body}',
      );
    }
    await _loadProducts();
  }

  Future<void> _deleteProduct(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/api/libros/$id'));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Error al eliminar (${response.statusCode}): ${response.body}',
      );
    }
    await _loadProducts();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _openProductForm({Map<String, dynamic>? existing}) async {
    final isEditing = existing != null;
    final id = int.tryParse('${existing?['id'] ?? 0}') ?? 0;

    final autorMap = existing?['autor'] as Map<String, dynamic>?;
    final categoriaMap = existing?['categoria'] as Map<String, dynamic>?;

    final tituloCtrl = TextEditingController(
      text: (existing?['titulo'] ?? '').toString(),
    );
    final isbnCtrl = TextEditingController(
      text: (existing?['isbn'] ?? '').toString(),
    );
    final anioCtrl = TextEditingController(
      text: (existing?['anioPublicacion'] ?? '2024').toString(),
    );
    final stockTotalCtrl = TextEditingController(
      text: (existing?['stockTotal'] ?? '10').toString(),
    );
    final stockDispCtrl = TextEditingController(
      text: (existing?['stockDisponible'] ?? '10').toString(),
    );
    final imageUrlCtrl = TextEditingController(
      text: (existing?['imageUrl'] ?? '').toString(),
    );
    final autorIdCtrl = TextEditingController(
      text: (autorMap?['id'] ?? '1').toString(),
    );
    final categoriaIdCtrl = TextEditingController(
      text: (categoriaMap?['id'] ?? '1').toString(),
    );

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        bool saving = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Editar libro' : 'Nuevo libro'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: tituloCtrl,
                        decoration: const InputDecoration(labelText: 'Título'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                      ),
                      TextFormField(
                        controller: isbnCtrl,
                        decoration: const InputDecoration(labelText: 'ISBN'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                      ),
                      TextFormField(
                        controller: anioCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Año publicación'),
                        keyboardType: TextInputType.number,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: stockTotalCtrl,
                              decoration:
                                  const InputDecoration(labelText: 'Stock total'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: stockDispCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Stock disp.'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: autorIdCtrl,
                              decoration:
                                  const InputDecoration(labelText: 'Autor ID'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: categoriaIdCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Categoría ID'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: imageUrlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'URL imagen (Supabase)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => saving = true);

                          final payload = _buildPayload(
                            id: id,
                            titulo: tituloCtrl.text.trim(),
                            isbn: isbnCtrl.text.trim(),
                            anioPublicacion:
                                int.tryParse(anioCtrl.text.trim()) ?? 2024,
                            stockTotal:
                                int.tryParse(stockTotalCtrl.text.trim()) ?? 0,
                            stockDisponible:
                                int.tryParse(stockDispCtrl.text.trim()) ?? 0,
                            imageUrl: imageUrlCtrl.text.trim(),
                            autorId: int.tryParse(autorIdCtrl.text.trim()) ?? 1,
                            categoriaId:
                                int.tryParse(categoriaIdCtrl.text.trim()) ?? 1,
                          );

                          try {
                            if (isEditing) {
                              await _updateProduct(id, payload);
                            } else {
                              await _createProduct(payload);
                            }
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            _showSnack(
                              isEditing
                                  ? 'Libro actualizado en PostgreSQL'
                                  : 'Libro creado en PostgreSQL',
                            );
                          } catch (e) {
                            setDialogState(() => saving = false);
                            _showSnack(e.toString(), isError: true);
                          }
                        },
                  child: Text(saving ? 'Guardando...' : 'Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final id = int.tryParse('${item['id'] ?? ''}');
    final titulo = (item['titulo'] ?? 'este registro').toString();
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar libro'),
        content: Text('¿Seguro que deseas eliminar "$titulo"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _deleteProduct(id);
      _showSnack('Libro eliminado');
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    }
  }

  Widget _buildNetworkErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              'Servidor no disponible',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'No se pudo conectar con la API en localhost:8090. Verifica que el backend esté encendido.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _loadProducts,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    final categories = _categories;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Buscar por título o autor...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat),
                selected: selected,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBookCard(BuildContext context, Map<String, dynamic> item) {
    final titulo = (item['titulo'] ?? 'Sin título').toString();
    final imageUrl = (item['imageUrl'] ?? '').toString().trim();
    final stock = int.tryParse('${item['stockDisponible'] ?? 0}') ?? 0;

    final autorMap = item['autor'] as Map<String, dynamic>?;
    final categoriaMap = item['categoria'] as Map<String, dynamic>?;
    final autorNombre = (autorMap?['nombre'] ?? 'Autor desconocido').toString();
    final categoriaNombre = (categoriaMap?['nombre'] ?? 'General').toString();

    final bool pocoStock = stock < 5;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                imageUrl.isEmpty
                    ? Container(
                        color: Colors.grey.shade200,
                        child: const Icon(
                          Icons.menu_book_rounded,
                          size: 40,
                          color: Colors.grey,
                        ),
                      )
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey.shade200,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                if (pocoStock)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade700,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Poco stock',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 16,
                          color: Colors.white,
                          tooltip: 'Editar',
                          icon: const Icon(Icons.edit),
                          onPressed: () => _openProductForm(existing: item),
                        ),
                      ),
                      const SizedBox(width: 4),
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 16,
                          color: Colors.redAccent.shade100,
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete),
                          onPressed: () => _confirmDelete(item),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoriaNombre.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  autorNombre,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Disp: $stock',
                      style: TextStyle(
                        fontSize: 12,
                        color: pocoStock
                            ? Colors.orange.shade800
                            : Colors.grey.shade700,
                        fontWeight:
                            pocoStock ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = _filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildNetworkErrorView()
              : Column(
                  children: [
                    _buildSearchAndFilters(),
                    Expanded(
                      child: visibleProducts.isEmpty
                          ? const Center(
                              child: Text(
                                'No hay resultados con los filtros actuales',
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(12),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                              itemCount: visibleProducts.length,
                              itemBuilder: (context, index) => _buildBookCard(
                                context,
                                visibleProducts[index]
                                    as Map<String, dynamic>,
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}