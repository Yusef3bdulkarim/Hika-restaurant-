import 'package:equatable/equatable.dart';

/// The single branch, for pickup. `AppConfig.fromJson` rejects blank text and
/// a [mapsUrl] that is not an absolute `https` link, so this class trusts its
/// input.
final class Branch extends Equatable {
  const Branch({
    required this.name,
    required this.address,
    required this.mapsUrl,
  });

  final String name;
  final String address;

  /// Absolute `https` link that opens the branch in a maps app.
  final String mapsUrl;

  @override
  List<Object> get props => [name, address, mapsUrl];
}
