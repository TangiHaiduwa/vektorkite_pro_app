import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vektorkit_pro/core/widgets/enter_transition.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';
import 'package:vektorkit_pro/features/provider/application/sell_products_controller.dart';
import 'package:vektorkit_pro/features/provider/domain/store_models.dart';

class SellProductsScreen extends ConsumerStatefulWidget {
  const SellProductsScreen({super.key});

  @override
  ConsumerState<SellProductsScreen> createState() => _SellProductsScreenState();
}

class _SellProductsScreenState extends ConsumerState<SellProductsScreen> {
  final _storeNameController = TextEditingController();
  final _storePhoneController = TextEditingController();
  final _storeCityController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _linkStoreIdController = TextEditingController();
  final _currency = NumberFormat.currency(symbol: 'NAD ');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(sellProductsControllerProvider.notifier).load(),
    );
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _storePhoneController.dispose();
    _storeCityController.dispose();
    _storeAddressController.dispose();
    _linkStoreIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellProductsControllerProvider);
    final controller = ref.read(sellProductsControllerProvider.notifier);
    final providerProfile = ref.watch(providerControllerProvider).profile;
    final isVerifiedProvider = providerProfile?.canAcceptJobs ?? false;
    final store = state.store;

    if (store != null) {
      _storeNameController.text = store.name;
      _storePhoneController.text = store.phone ?? '';
      _storeCityController.text = store.city;
      _storeAddressController.text = store.address;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Store & Products')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : EnterTransition(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          state.errorMessage!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    _sectionCard(
                      title: store == null ? 'Create Store' : 'Store Profile',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        TextField(
                          controller: _storeNameController,
                          decoration: const InputDecoration(labelText: 'Store name'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _storePhoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Phone'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _storeCityController,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _storeAddressController,
                          decoration: const InputDecoration(labelText: 'Address'),
                        ),
                        const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: state.isSaving
                                  ? null
                                  : () async {
                                      if (!isVerifiedProvider) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Provider verification required to create a store.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      final name = _storeNameController.text.trim();
                                      final city = _storeCityController.text.trim();
                                      final address =
                                          _storeAddressController.text.trim();
                                    if (name.isEmpty || city.isEmpty || address.isEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Store name, city and address are required.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    final saved = await controller.saveStore(
                                      StoreUpsertInput(
                                        id: store?.id,
                                        name: name,
                                        phone: _storePhoneController.text.trim().isEmpty
                                            ? null
                                            : _storePhoneController.text.trim(),
                                        city: city,
                                        address: address,
                                      ),
                                    );
                                    if (!context.mounted || saved == null) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Store saved.')),
                                    );
                                  },
                            child: Text(store == null ? 'Create Store' : 'Save Store'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text('Status: '),
                            Text(
                              store?.status.name.toUpperCase() ?? 'PENDING',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        if (store != null &&
                            store.status != ProviderStoreStatus.approved)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Store visibility is pending. Contact support if this persists.',
                            ),
                          ),
                      ],
                    ),
                  ),
                    if (store == null) ...[
                      const SizedBox(height: 12),
                    _sectionCard(
                      title: 'Link Existing Store',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _linkStoreIdController,
                            decoration: const InputDecoration(
                              labelText: 'Existing store ID',
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: state.isSaving
                                  ? null
                                  : () async {
                                      if (!isVerifiedProvider) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Provider verification required to link a store.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      final storeId =
                                          _linkStoreIdController.text.trim();
                                      if (storeId.isEmpty) return;
                                      final linked =
                                          await controller.linkStoreById(storeId);
                                      if (!context.mounted || linked == null) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Store linked successfully.'),
                                        ),
                                      );
                                    },
                              child: const Text('Link Store'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ],
                    if (store != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Products',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _openProductEditor(
                              context,
                              ref,
                              existing: null,
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (state.products.isEmpty)
                        _emptyProducts()
                      else
                        ...state.products.map(
                          (product) => _productTile(
                            product: product,
                            onEdit: () => _openProductEditor(
                              context,
                              ref,
                              existing: product,
                            ),
                            onDelete: () async {
                              final ok = await controller.deleteProduct(product.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok ? 'Deleted product.' : 'Unable to delete.',
                                  ),
                                ),
                              );
                            },
                            currency: _currency,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

Future<void> _openProductEditor(
  BuildContext context,
  WidgetRef ref, {
  required ProviderProduct? existing,
}) async {
  final state = ref.read(sellProductsControllerProvider);
  final controller = ref.read(sellProductsControllerProvider.notifier);
  final store = state.store;
  if (store == null) return;

  final titleController = TextEditingController(text: existing?.title ?? '');
  final descriptionController = TextEditingController(
    text: existing?.description ?? '',
  );
  final priceController = TextEditingController(
    text: existing == null ? '' : existing.priceNad.toStringAsFixed(2),
  );
  final stockController = TextEditingController(
    text: existing?.stockQty.toString() ?? '0',
  );
  final imageUrlController = TextEditingController(
    text: existing?.images.isNotEmpty == true ? existing!.images.first : '',
  );

  String? categoryId = existing?.categoryId;
  String? subcategoryId = existing?.subcategoryId;
  bool isActive = existing?.isActive ?? true;
  bool isSponsored = existing?.isSponsored ?? false;

  if (categoryId != null && categoryId.isNotEmpty) {
    await controller.loadSubcategories(categoryId);
  }
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setStateSheet) {
          final localState = ref.watch(sellProductsControllerProvider);
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    existing == null ? 'Create Product' : 'Edit Product',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descriptionController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Price (NAD)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: stockController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stock quantity'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imageUrlController,
                    decoration: const InputDecoration(
                      labelText: 'Image URL (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: categoryId,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: localState.categories
                        .map(
                          (item) => DropdownMenuItem<String>(
                            value: item.id,
                            child: Text(item.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) async {
                      setStateSheet(() {
                        categoryId = value;
                        subcategoryId = null;
                      });
                      if (value != null) {
                        await controller.loadSubcategories(value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: subcategoryId,
                    decoration: const InputDecoration(
                      labelText: 'Subcategory (optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('None'),
                      ),
                      ...localState.subcategories.map(
                        (item) => DropdownMenuItem<String>(
                          value: item.id,
                          child: Text(item.name),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setStateSheet(() => subcategoryId = value == '' ? null : value);
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    value: isActive,
                    onChanged: (value) => setStateSheet(() => isActive = value),
                    title: const Text('Product active'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  SwitchListTile(
                    value: isSponsored,
                    onChanged: (value) => setStateSheet(() => isSponsored = value),
                    title: const Text('Sponsored'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: localState.isSaving
                          ? null
                          : () async {
                              if (categoryId == null ||
                                  categoryId!.isEmpty ||
                                  titleController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Title and category are required.'),
                                  ),
                                );
                                return;
                              }
                              final price = double.tryParse(priceController.text.trim());
                              final stock = int.tryParse(stockController.text.trim());
                              if (price == null || stock == null || price < 0 || stock < 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Enter valid price and stock values.'),
                                  ),
                                );
                                return;
                              }
                              final imageUrl = imageUrlController.text.trim();
                              final saved = await controller.saveProduct(
                                ProviderProductInput(
                                  id: existing?.id,
                                  storeId: store.id,
                                  categoryId: categoryId!,
                                  subcategoryId: subcategoryId,
                                  title: titleController.text.trim(),
                                  description: descriptionController.text.trim().isEmpty
                                      ? null
                                      : descriptionController.text.trim(),
                                  priceNad: price,
                                  images: imageUrl.isEmpty
                                      ? const <String>[]
                                      : <String>[imageUrl],
                                  stockQty: stock,
                                  isActive: isActive,
                                  isSponsored: isSponsored,
                                ),
                              );
                              if (!context.mounted || saved == null) return;
                              Navigator.of(context).pop();
                            },
                      child: localState.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Product'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _sectionCard({required String title, required Widget child}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x11000000)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

Widget _emptyProducts() {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x11000000)),
    ),
    child: const ListTile(
      title: Text('No products yet'),
      subtitle: Text('Add your first product listing.'),
    ),
  );
}

Widget _productTile({
  required ProviderProduct product,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
  required NumberFormat currency,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x11000000)),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFF4EBFF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF6D28D9)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                '${currency.format(product.priceNad)} · Stock ${product.stockQty}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ],
    ),
  );
}
