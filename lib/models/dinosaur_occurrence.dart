import 'package:latlong2/latlong.dart';

class DinosaurOccurrence {
  final String id;
  final String taxonName;
  final LatLng position;
  final String? genus;
  final String? family;
  final String? order;

  const DinosaurOccurrence({
    required this.id,
    required this.taxonName,
    required this.position,
    this.genus,
    this.family,
    this.order,
  });

  String get iconAsset {
    final tna = taxonName;
    final fml = family ?? '';
    if (tna == 'Iguanodon' || tna == 'Rhabdodon')
      return 'assets/icons/paw_iguanodon.png';
    if (tna == 'Tyrannosaurus' || fml == 'Tyrannosauridae')
      return 'assets/icons/paw_tyrannosaur.png';
    if (tna == 'Triceratops' || fml == 'Ceratopsidae')
      return 'assets/icons/paw_triceratops.png';
    if (tna == 'Megalosaurus') return 'assets/icons/paw_megalosaur.png';
    if (tna == 'Nodosaurus' || fml == 'Ankylosauridae')
      return 'assets/icons/paw_nodosaur.png';
    if (tna == 'Diplodocus' ||
        tna == 'Apatosaurus' ||
        tna == 'Brachiosaurus' ||
        tna == 'Titanosaurus' ||
        tna == 'Titanosauridae')
      return 'assets/icons/paw_diplodocus.png';
    if (tna == 'Plateosaurus') return 'assets/icons/paw_plateosaur.png';
    if (tna == 'Coelurosaurus' || fml == 'Dromaeosauridae')
      return 'assets/icons/paw_coelurosaur.png';
    if (tna == 'Hypsilophodon' || tna == 'Compsognathus')
      return 'assets/icons/paw_hypsilophodon.png';
    if (tna == 'Stegosaurus' || fml == 'Stegosauridae')
      return 'assets/icons/paw_stegosaur.png';
    return 'assets/icons/paw_herbivore.png';
  }

  factory DinosaurOccurrence.fromJson(Map<String, dynamic> json) {
    final lat = double.tryParse(json['lat']?.toString() ?? '');
    final lng = double.tryParse(json['lng']?.toString() ?? '');

    return DinosaurOccurrence(
      id: json['oid'] as String? ?? '',
      taxonName: json['tna'] as String? ?? 'Unknown',
      position: LatLng(lat ?? 0.0, lng ?? 0.0),
      genus: json['gnl'] as String?,
      family: json['fml'] as String?,
      order: json['odl'] as String?,
    );
  }
}
