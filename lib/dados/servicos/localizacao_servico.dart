import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class ReferenciaLocalizacao {
  final LatLng ponto;
  final bool doUsuario;

  const ReferenciaLocalizacao({required this.ponto, required this.doUsuario});
}

class LocalizacaoServico {
  static const LatLng barreiras = LatLng(-12.1440, -44.9980);
  static const double raioBarreirasKm = 60;

  Future<ReferenciaLocalizacao> obterReferencia() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const ReferenciaLocalizacao(ponto: barreiras, doUsuario: false);
      }
      var permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }
      if (permissao == LocationPermission.denied ||
          permissao == LocationPermission.deniedForever) {
        return const ReferenciaLocalizacao(ponto: barreiras, doUsuario: false);
      }
      final posicao = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return ReferenciaLocalizacao(
        ponto: LatLng(posicao.latitude, posicao.longitude),
        doUsuario: true,
      );
    } catch (_) {
      return const ReferenciaLocalizacao(ponto: barreiras, doUsuario: false);
    }
  }

  double distanciaKm(LatLng origem, LatLng destino) {
    return const Distance().as(LengthUnit.Kilometer, origem, destino);
  }
}
