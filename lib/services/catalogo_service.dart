import '../core/constants/app_constants.dart';
import '../models/campana.dart';
import '../models/producto.dart';
import 'supabase_service.dart';

class CatalogoService {
  Future<Campana?> campanaVigente() async {
    final data = await SupabaseService.client
        .from('campanas')
        .select()
        .eq('vigente', true)
        .maybeSingle();
    return data == null ? null : Campana.fromJson(data);
  }

  Future<List<Producto>> productos(String campanaId) async {
    final data = await SupabaseService.client
        .from('productos')
        .select()
        .eq('campana_id', campanaId)
        .order('nombre');
    return data.map(Producto.fromJson).toList();
  }

  /// URL pública de la imagen en Storage (null si el producto no tiene).
  String? urlImagen(String? path) {
    if (path == null || path.isEmpty) return null;
    return SupabaseService.client.storage
        .from(AppConstants.bucketProductos)
        .getPublicUrl(path);
  }
}