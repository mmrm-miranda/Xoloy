import 'package:flutter/material.dart';
import '../../core/theme/xoloy_colors.dart';
import 'models/product_model.dart';
import 'widgets/products_header.dart';
import 'widgets/business_info_bar.dart';
import 'widgets/product_category_section.dart';
import 'widgets/add_product_button.dart';

class ProductsScreen extends StatefulWidget {
  final String negocioId;
  final String businessName;
  final String businessSubtitle;
  final List<ProductCategoryModel> categories;
  final VoidCallback onAddProduct;
  final VoidCallback onPublish;

  const ProductsScreen({
    super.key,
    required this.negocioId,
    required this.businessName,
    required this.businessSubtitle,
    required this.categories,
    required this.onAddProduct,
    required this.onPublish,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<ProductCategoryModel> _categories = [];
  bool _loading = true;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _categories = widget.categories;
    _loadCategorias();
  }

  Future<void> _loadCategorias() async {
    try {
      // TODO: cargar categorías desde Supabase
      setState(() { _categories = []; });
    } catch (_) {
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _showAddDialog() async {
    await showDialog(
      context: context,
      builder: (_) => _AddProductDialog(
        negocioId: widget.negocioId,
        onSaved: _loadCategorias,
      ),
    );
  }

  Future<void> _handlePublish() async {
    setState(() => _publishing = true);
    try {
      // TODO: publicar negocio en Supabase
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Negocio publicado exitosamente!'),
          backgroundColor: XoloyColors.sagebrush,
        ),
      );
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: XoloyColors.canyonRust,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      body: Column(
        children: [
          const ProductsHeader(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: XoloyColors.canyonRust))
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BusinessInfoBar(
                          name: widget.businessName,
                          subtitle: widget.businessSubtitle,
                        ),
                        for (final cat in _categories)
                          ProductCategorySection(category: cat),
                        AddProductButton(onTap: _showAddDialog),
                      ],
                    ),
                  ),
          ),
          _PublishButton(onPublish: _handlePublish, loading: _publishing),
        ],
      ),
    );
  }
}

class _AddProductDialog extends StatefulWidget {
  final String negocioId;
  final VoidCallback onSaved;

  const _AddProductDialog({required this.negocioId, required this.onSaved});

  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _catController = TextEditingController();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _emojiController = TextEditingController();
  bool _loading = false;
  String? _selectedCatId;
  List<Map<String, dynamic>> _existingCats = [];

  @override
  void initState() {
    super.initState();
    _loadCats();
  }

  Future<void> _loadCats() async {
    try {
      // TODO: cargar categorías desde Supabase
      setState(() { _existingCats = []; });
    } catch (_) {}
  }

  Future<void> _save() async {
    final prodName = _nameController.text.trim();
    final precio = _priceController.text.trim();

    if (prodName.isEmpty || precio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nombre y precio son obligatorios')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      // TODO: guardar categoría y producto en Supabase
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: XoloyColors.canyonRust,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _catController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _emojiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: XoloyColors.tarjetaClara,
      title: const Text(
        'Agregar producto',
        style: TextStyle(fontWeight: FontWeight.bold, color: XoloyColors.textoOscuro),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_existingCats.isNotEmpty) ...[
              const Text('Categoría existente', style: TextStyle(fontSize: 12, color: XoloyColors.grisXolo)),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _selectedCatId,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: _existingCats.map((c) => DropdownMenuItem<String>(
                  value: c['id'] as String,
                  child: Text(c['nombre'] as String),
                )).toList(),
                onChanged: (v) => setState(() => _selectedCatId = v),
              ),
              const SizedBox(height: 8),
              const Text('— o crea una nueva —', style: TextStyle(fontSize: 11, color: XoloyColors.grisXolo)),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _catController,
              style: const TextStyle(color: XoloyColors.textoOscuro),
              decoration: InputDecoration(
                labelText: 'Nueva categoría (opcional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emojiController,
              style: const TextStyle(color: XoloyColors.textoOscuro),
              decoration: InputDecoration(
                labelText: 'Emoji (opcional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: XoloyColors.textoOscuro),
              decoration: InputDecoration(
                labelText: 'Nombre del producto *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: XoloyColors.textoOscuro),
              decoration: InputDecoration(
                labelText: 'Precio *',
                prefixText: '\$',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text('Cancelar', style: TextStyle(color: XoloyColors.paintedMesa)),
        ),
        ElevatedButton(
          onPressed: _loading ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: XoloyColors.canyonRust,
            foregroundColor: XoloyColors.desertBloom,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: XoloyColors.desertBloom, strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}

class _PublishButton extends StatelessWidget {
  final VoidCallback onPublish;
  final bool loading;

  const _PublishButton({required this.onPublish, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: XoloyColors.desertBloom,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: loading ? null : onPublish,
          style: ElevatedButton.styleFrom(
            backgroundColor: XoloyColors.canyonRust,
            foregroundColor: XoloyColors.desertBloom,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            elevation: 0,
          ),
          child: loading
              ? const CircularProgressIndicator(color: XoloyColors.desertBloom)
              : const Text('Publicar mi negocio', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
