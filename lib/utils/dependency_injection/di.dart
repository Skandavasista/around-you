import 'package:around_you/service/hive/hive.dart';
import 'package:around_you/service/location_service/location_service.dart';
import 'package:get_it/get_it.dart';

final locator = GetIt.I;
void setupLocator() {
  locator.registerSingleton<HiveBoxService>(HiveBoxService());
  locator.registerSingleton<LocationService>(LocationService());
}
