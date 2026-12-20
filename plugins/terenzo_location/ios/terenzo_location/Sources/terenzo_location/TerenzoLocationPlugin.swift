import CoreLocation
import Flutter
import UIKit

/// Čita trenutnu lokaciju kroz `CoreLocation`. Veza sa Dartom je `LocationHostApi`
/// (generisano iz `pigeons/location_api.dart`).
///
/// Ishodi: lokacija, `denied` (korisnik nije dao dozvolu ili je ograničena) i `unavailable`
/// (dozvola postoji, ali lokacije nema). Aplikacija mora da ima
/// `NSLocationWhenInUseUsageDescription` u `Info.plist`.
public class TerenzoLocationPlugin: NSObject, FlutterPlugin, LocationHostApi, CLLocationManagerDelegate {
  private let manager = CLLocationManager()

  // Pozivi koji čekaju odgovor korisnika ili lokaciju; jedno čitanje služi sve.
  private var waiting: [(Result<NativeLocation, Error>) -> Void] = []
  private var reading = false

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = TerenzoLocationPlugin()
    LocationHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  override init() {
    super.init()
    manager.delegate = self
    // Za redosled terena po udaljenosti dovoljna je gruba lokacija; štedi bateriju.
    manager.desiredAccuracy = kCLLocationAccuracyKilometer
  }

  // Pigeon poziva ovu funkciju na glavnoj niti; tok ispod radi sa povratnim pozivima.
  func currentLocation() async throws -> NativeLocation {
    try await withCheckedThrowingContinuation { continuation in
      locate { continuation.resume(with: $0) }
    }
  }

  private func locate(completion: @escaping (Result<NativeLocation, Error>) -> Void) {
    DispatchQueue.main.async {
      switch self.manager.authorizationStatus {
      case .denied:
        // Sistem više ne pita: korisnika vodimo u podešavanja aplikacije, gde dozvolu može da uključi.
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url)
        }
        completion(.success(NativeLocation(status: .denied)))
      case .restricted:
        completion(.success(NativeLocation(status: .denied)))
      case .notDetermined:
        self.waiting.append(completion)
        // Odgovor korisnika stiže u `locationManagerDidChangeAuthorization`.
        self.manager.requestWhenInUseAuthorization()
      case .authorizedAlways, .authorizedWhenInUse:
        self.waiting.append(completion)
        self.startReading()
      @unknown default:
        completion(.success(NativeLocation(status: .unavailable)))
      }
    }
  }

  private func startReading() {
    if reading { return }
    reading = true
    manager.requestLocation()
  }

  private func finish(_ result: NativeLocation) {
    reading = false
    let callbacks = waiting
    waiting = []
    for callback in callbacks { callback(.success(result)) }
  }

  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if waiting.isEmpty { return }
    switch manager.authorizationStatus {
    case .notDetermined:
      break
    case .denied, .restricted:
      finish(NativeLocation(status: .denied))
    case .authorizedAlways, .authorizedWhenInUse:
      startReading()
    @unknown default:
      finish(NativeLocation(status: .unavailable))
    }
  }

  public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let location = locations.last else {
      finish(NativeLocation(status: .unavailable))
      return
    }
    finish(
      NativeLocation(
        status: .found,
        latitude: location.coordinate.latitude,
        longitude: location.coordinate.longitude
      )
    )
  }

  public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    if let failure = error as? CLError, failure.code == .denied {
      finish(NativeLocation(status: .denied))
    } else {
      finish(NativeLocation(status: .unavailable))
    }
  }
}
