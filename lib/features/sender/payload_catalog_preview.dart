import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import 'phone_payload_catalog.dart';
import 'group_payload_catalog.dart';

/// UI-only preview. No network requests or destructive execution.
class PayloadCatalogPreview extends StatelessWidget {
  const PayloadCatalogPreview({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(title: const Text('X-ONXY • Katalog'), bottom: const TabBar(tabs: [
        Tab(icon: Icon(Icons.phone_android), text: 'Nomor'),
        Tab(icon: Icon(Icons.groups), text: 'Grup'),
      ])),
      body: NebulaPageBody(child: const TabBarView(children: [
        _CatalogList(items: PhonePayloadCatalog.bugs),
        _CatalogList(items: GroupPayloadCatalog.groupbugs),
      ])),
    ),
  );
}

class _CatalogList extends StatelessWidget {
  final List<Map<String, String>> items;
  const _CatalogList({required this.items});
  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: items.length,
    itemBuilder: (context, i) => Card(child: ListTile(
      leading: const Icon(Icons.inventory_2_outlined),
      title: Text(items[i]['bug_name'] ?? ''),
      subtitle: Text(items[i]['bug_id'] ?? ''),
      trailing: const Icon(Icons.visibility_outlined),
    )),
  );
}
