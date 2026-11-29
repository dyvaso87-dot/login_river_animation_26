import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'login_screen.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  static const String baseUrl = 'http://localhost:8090';

  Future<List<dynamic>> fetchProducts() async {
    final response = await http.get(Uri.parse('$baseUrl/api/libros'));

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded;
      }
      throw Exception('La respuesta no es una lista de libros');
    } else {
      throw Exception('Error al cargar libros: ${response.statusCode}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        actions: [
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
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: fetchProducts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final products = snapshot.data ?? [];
          if (products.isEmpty) {
            return const Center(child: Text('No hay productos registrados'));
          }

          return ListView.builder(
            itemCount: products.length,
            itemBuilder: (context, index) {
final item = products[index] as Map<String, dynamic>;

final titulo = item['titulo'] ?? 'Sin título';
final isbn = item['isbn'] ?? 'Sin ISBN';
final anio = item['anioPublicacion'] ?? '';
final stockDisp = item['stockDisponible'] ?? 0;
final imageUrl = item['imageUrl']?.toString().trim() ?? '';

final autorMap = item['autor'] as Map<String, dynamic>?;
final categoriaMap = item['categoria'] as Map<String, dynamic>?;

final autorNombre = autorMap?['nombre'] ?? 'Autor desconocido';
final categoriaNombre = categoriaMap?['nombre'] ?? 'Sin categoría';

Widget fallbackImage() {
  return Container(
    width: 56,
    height: 56,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.grey.shade200,
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
  );
}

return ListTile(
  leading: ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: imageUrl.isEmpty
        ? fallbackImage()
        : Image.network(
            imageUrl,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return fallbackImage();
            },
          ),
  ),
  title: Text(titulo.toString()),
  subtitle: Text(
    'Autor: $autorNombre · Categoría: $categoriaNombre\nISBN: $isbn · Año: $anio',
  ),
  isThreeLine: true,
  trailing: Text('Stock: $stockDisp'),
);
            },
          );
        },
      ),
    );
  }
}