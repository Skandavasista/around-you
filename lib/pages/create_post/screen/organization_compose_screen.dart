import 'dart:io';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/api_client/api_exception.dart';
import 'package:around_you/pages/create_post/repository/create_post_repository.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/onboarding/widget/adult_content_pop.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

/// An edit must be constructed from an authoritative /orgs/postsv2 row.
/// The original property flag must never be inferred from a feed category.
class OrganizationComposeEdit {
  const OrganizationComposeEdit({required this.postId, required this.isPropertyPost,
    required this.caption, required this.showLocation, this.media = const [],
    this.propertyStatus, this.location, this.fromTime, this.toTime});
  final String postId, caption;
  final bool isPropertyPost;
  final bool? showLocation;
  final List<String> media;
  final String? propertyStatus;
  final LatLng? location;
  final DateTime? fromTime, toTime;
}

class OrganizationComposeScreen extends StatefulWidget {
  const OrganizationComposeScreen({super.key, required this.name, this.photo,
    this.registeredAddress, this.edit});
  final String name;
  final String? photo, registeredAddress;
  final OrganizationComposeEdit? edit;
  @override
  State<OrganizationComposeScreen> createState() => _OrganizationComposeScreenState();
}

class _OrganizationComposeScreenState extends State<OrganizationComposeScreen> {
  static const green = Color(0xFF32B526);
  static const endpoint = '${ApiRoute.baseURL}/orgs/compose';
  final _caption = TextEditingController();
  final _repo = CreatePostRepository();
  final _media = <PlatformFile>[];
  final _uploaded = <String, String>{};
  // Only an explicit Adult_Content=false is approval for this uploaded URL.
  final _adultVerdicts = <String, bool>{};
  bool _checkingMedia = false;
  bool get _hasBlockedMedia => _media.any((file) => _adultVerdicts[file.path] == true);
  bool get _hasUncheckedMedia => _media.any((file) => !_adultVerdicts.containsKey(file.path));
  bool get _mediaApproved => _media.every((file) =>
      _uploaded.containsKey(file.path) && _adultVerdicts[file.path] == false);
  late final String? _uid;
  bool _property = false, _show = true, _offers = false, _busy = false, _picking = false;
  String? _status = 'available';
  String _editVisibility = 'keep';
  LatLng? _pin;
  final _locationSearchController = TextEditingController();
  final _manualAddressController = TextEditingController();
  GoogleMapController? _mapController;
  bool _fetchingLocation = false, _resolvingLocation = false, manualAddress = false;
  String? _locationError, _manualResolvedAddress;
  bool get _locationBusy => _fetchingLocation || _resolvingLocation;
  DateTime? _from, _to;
  String? _error;
  int _index = 0;
  final PageController _mediaController = PageController();
  bool get _editing => widget.edit != null;
  bool get _sameAccount => _uid != null && FirebaseAuth.instance.currentUser?.uid == _uid;
  bool get _video => _media.length == 1 && _media.first.extension?.toLowerCase() == 'mp4';
  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    final edit = widget.edit;
    if (edit != null) {
      _caption.text = edit.caption; _property = edit.isPropertyPost;
      _show = edit.showLocation ?? true;
      _status = ['available','rented','sold'].contains(edit.propertyStatus) ? edit.propertyStatus : null;
      _pin = edit.location; _from = edit.fromTime; _to = edit.toTime;
      _offers = _from != null || _to != null;
      _locationSearchController.text = widget.registeredAddress ?? '';
      if (_pin != null) _loadExistingAddress(_pin!);
    }
  }
  Future<void> _loadExistingAddress(LatLng point) async {
    try {
      final place = await _indiaPlacemark(point);
      if (!mounted || _pin != point || _locationBusy || _locationSearchController.text.isNotEmpty) return;
      _locationSearchController.text = _formattedAddress(place);
    } catch (_) { /* Preserve the existing pin if address lookup fails. */ }
  }
  @override
  void dispose() { _mediaController.dispose(); _caption.dispose(); _locationSearchController.dispose(); _manualAddressController.dispose(); super.dispose(); }

  bool _add(List<PlatformFile> files) {
    // Ignore duplicate paths so approval and removal remain one-to-one.
    final paths = _media.map((file) => file.path).toSet();
    final additions = files.where((file) => paths.add(file.path)).toList();
    if (additions.isEmpty) return false;
    final proposed = [..._media, ...additions];
    final ext = proposed.map((f) => f.extension?.toLowerCase()).toList();
    final valid = proposed.every((f) => f.path != null && f.size > 0 &&
        f.size <= (f.extension?.toLowerCase() == 'mp4' ? 50 : 30) * 1024 * 1024);
    if (!valid || !(ext.length == 1 && ext.first == 'mp4' ||
        ext.length <= 5 && ext.every((e) => ['jpg','jpeg','png'].contains(e)))) {
      setState(() => _error = 'Choose up to five JPG/PNG photos or one MP4 video, not both. Photos: max 30 MB; video: max 50 MB.');
      return false;
    }
    setState(() { _media.addAll(additions); _error = null; });
    return true;
  }
  Future<void> _pick(bool camera) async {
    if (_busy || _picking || _editing || _video || _media.length >= 5) return;
    setState(() => _picking = true);
    try {
      if (camera) {
        final file = await ImagePicker().pickImage(source: ImageSource.camera);
        if (file == null) return;
        final size = await file.length();
        if (mounted && _sameAccount && _add([PlatformFile(name: file.name, path: file.path, size: size)])) {
          await _checkSelectedMedia();
        }
      } else {
        final result = await FilePicker.platform.pickFiles(type: FileType.custom,
          allowedExtensions: _media.isEmpty ? ['jpg','jpeg','png','mp4'] : ['jpg','jpeg','png'], allowMultiple: true);
        if (mounted && _sameAccount && result != null && _add(result.files)) {
          await _checkSelectedMedia();
        }
      }
    } catch (_) { if (mounted) setState(() => _error = 'Unable to select media. Please try again.'); }
    finally { if (mounted) setState(() => _picking = false); }
  }
  Future<void> _date(bool start) async {
    final now = DateTime.now();
    final selected = await showDatePicker(context: context,
      initialDate: (start ? _from : _to)?.toUtc().add(const Duration(hours: 5, minutes: 30)) ?? now,
      firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (selected == null || !mounted) return;
    setState(() {
      // Date choices represent calendar days in India, not device time zone.
      final day = DateTime.utc(selected.year, selected.month, selected.day)
          .subtract(const Duration(hours: 5, minutes: 30));
      if (start) { _from = day; } else { _to = day.add(const Duration(hours: 23, minutes: 59, seconds: 59)); }
    });
  }
  String _isoIndia(DateTime value) => '${value.toUtc().add(const Duration(hours: 5, minutes: 30)).toIso8601String().replaceFirst(RegExp(r'Z$'), '')}+05:30';
  String _day(DateTime? value) {
    if (value == null) return 'Select date';
    final day = value.toUtc().add(const Duration(hours: 5, minutes: 30));
    return '${day.day}/${day.month}/${day.year}';
  }
  Future<Placemark> _indiaPlacemark(LatLng location) async {
    final places = await placemarkFromCoordinates(
      location.latitude, location.longitude,
    ).timeout(const Duration(seconds: 15));
    for (final place in places) {
      if (place.isoCountryCode?.toUpperCase() == 'IN') return place;
    }
    throw StateError('Please select a location within India.');
  }

  String _formattedAddress(Placemark place) => [
    place.name, place.street, place.subLocality, place.locality,
    place.administrativeArea, place.postalCode, place.country,
  ].whereType<String>().where((value) => value.trim().isNotEmpty).toSet().join(', ');

  Future<void> _commitLocation(LatLng location, String address) async {
    if (!mounted) return;
    setState(() {
      _pin = location;
      _locationError = null;
      if (address.isNotEmpty) {
        _locationSearchController.text = address;
        _locationSearchController.selection = TextSelection.collapsed(offset: address.length);
      }
    });
    // The marker and selected coordinates are already stored even if the
    // native map is not ready yet. onMapCreated handles that case.
    try {
      await _mapController?.animateCamera(CameraUpdate.newLatLngZoom(location, 16));
    } catch (_) { /* Map may have been disposed while navigating. */ }
  }

  Future<void> _moveToLocation(LatLng location, {String? address}) async {
    if (_busy || !_property || _locationBusy || !mounted) return;
    setState(() {
      _resolvingLocation = true;
      _locationError = null;
      _manualResolvedAddress = null;
      manualAddress = false;
    });
    try {
      final place = await _indiaPlacemark(location);
      if (!mounted) return;
      await _commitLocation(location, address ?? _formattedAddress(place));
      if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    } catch (error) {
      if (mounted) setState(() {
        _locationError = error is StateError ? error.message.toString()
            : 'Could not verify the location in India. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  Future<bool> _resolveManualAddress() async {
    if (_busy || !_property || _locationBusy || !mounted) return false;
    final address = _manualAddressController.text.trim();
    if (address.isEmpty) {
      setState(() => _locationError = 'Enter an address in India.');
      return false;
    }
    if (_manualResolvedAddress == address && _pin != null) return true;
    setState(() { _resolvingLocation = true; _locationError = null; });
    try {
      // Search the address as written; do not silently substitute GPS or a
      // default city if the address cannot be resolved.
      final locations = await locationFromAddress(address)
          .timeout(const Duration(seconds: 15));
      if (locations.isEmpty) throw StateError('Address not found. Try the area and city.');
      final match = locations.first;
      final point = LatLng(match.latitude, match.longitude);
      final place = await _indiaPlacemark(point);
      if (!mounted || !manualAddress || _manualAddressController.text.trim() != address) return false;
      await _commitLocation(point, _formattedAddress(place));
      if (!mounted || !manualAddress || _manualAddressController.text.trim() != address) return false;
      setState(() => _manualResolvedAddress = address);
      FocusManager.instance.primaryFocus?.unfocus();
      return true;
    } catch (error) {
      if (mounted) setState(() => _locationError = error is StateError
          ? error.message.toString()
          : 'Could not find this address in India. Try the area and city or select a map location.');
      return false;
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  Future<void> _fetchCurrentLocation() async {
    if (_busy || !_property || _locationBusy) return;
    setState(() { _fetchingLocation = true; _locationError = null; _manualResolvedAddress = null; manualAddress = false; });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw StateError('Enable device location services and try again.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw StateError('Location permission is required. Enable it in app settings.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 20));
      final point = LatLng(position.latitude, position.longitude);
      final place = await _indiaPlacemark(point);
      if (!mounted) return;
      await _commitLocation(point, _formattedAddress(place));
    } catch (error) {
      if (mounted) setState(() => _locationError = error is StateError
          ? error.message.toString() : 'Could not verify your current location in India. Try again.');
    } finally {
      if (mounted) setState(() => _fetchingLocation = false);
    }
  }
  Future<String> _uploadFile(PlatformFile file) async {
    if (!mounted || !_sameAccount) throw StateError('Account changed');
    final path = file.path!;
    final cached = _uploaded[path];
    if (cached != null) return cached;
    final ext = file.extension!.toLowerCase();
    final response = await _repo.generateOrganizationPreassignedUrl(
      extension: ext, folder: 'organization-posts',
    ).timeout(const Duration(seconds: 45));
    if (!mounted || !_sameAccount) throw StateError('Account changed');
    final data = GenratePreAssignedUrlModel.fromJson(Map<String,dynamic>.from(response as Map));
    final url = Uri.tryParse(data.uploadUrl ?? '');
    final public = Uri.tryParse(data.publicUrl ?? '');
    if (url == null || url.scheme != 'https' || public == null || public.scheme != 'https') {
      throw StateError('Invalid upload response');
    }
    final upload = await http.put(url, headers: {
      'Content-Type': ext == 'mp4' ? 'video/mp4' : ext == 'png' ? 'image/png' : 'image/jpeg',
    }, body: await File(path).readAsBytes()).timeout(const Duration(minutes: 3));
    if (!mounted || !_sameAccount) throw StateError('Account changed');
    if (upload.statusCode < 200 || upload.statusCode >= 300) {
      throw StateError('Media upload failed');
    }
    _uploaded[path] = public.toString();
    return public.toString();
  }

  // Called immediately after camera/gallery selection, while _picking is true.
  Future<void> _checkSelectedMedia() async {
    if (!mounted || !_sameAccount || _checkingMedia || _editing) return;
    setState(() { _checkingMedia = true; _error = null; });
    var newlyBlocked = false;
    try {
      for (final file in List<PlatformFile>.of(_media)) {
        if (!mounted || !_sameAccount) return;
        final path = file.path!;
        if (_adultVerdicts.containsKey(path)) continue;
        try {
          final url = await _uploadFile(file);
          if (!mounted || !_sameAccount) return;
          debugPrint('[ORG_MEDIA_CHECK] POST /orgs/check_posts type=${file.extension}');
          final result = await _repo.checkAdultContentOrganization(url)
              .timeout(const Duration(minutes: 3));
          if (!mounted || !_sameAccount) return;
          if (result is! Map || result['Adult_Content'] is! bool) {
            throw const FormatException('Invalid moderation response');
          }
          final blocked = result['Adult_Content'] as bool;
          setState(() => _adultVerdicts[path] = blocked);
          newlyBlocked = newlyBlocked || blocked;
          debugPrint('[ORG_MEDIA_CHECK] adult_content=$blocked');
        } catch (error) {
          if (!mounted || !_sameAccount) return;
          // Missing or failed verdict never becomes an approved upload.
          debugPrint('[ORG_MEDIA_CHECK] failed type=${error.runtimeType}');
        }
      }
    } finally {
      if (mounted) setState(() => _checkingMedia = false);
    }
    if (!mounted || !_sameAccount) return;
    if (newlyBlocked) {
      final blockedIndex = _media.indexWhere((file) => _adultVerdicts[file.path] == true);
      if (blockedIndex >= 0) {
        setState(() => _index = blockedIndex);
        if (_mediaController.hasClients) _mediaController.jumpToPage(blockedIndex);
      }
      await AdultContentPop.show(context: context, isCaption: false, isComment: false);
    }
  }

  Future<void> _retryMediaChecks() async {
    if (_busy || _picking || _editing || !_hasUncheckedMedia || !_sameAccount) return;
    setState(() => _picking = true);
    try { await _checkSelectedMedia(); }
    finally { if (mounted) setState(() => _picking = false); }
  }

  List<String> _approvedMediaUrls() {
    if (!_sameAccount || !_mediaApproved) {
      throw StateError('Selected media has not passed moderation');
    }
    return _media.map((file) => _uploaded[file.path]!).toList();
  }

  Future<void> _submit() async {
    if (_busy || _picking || _locationBusy || (!_editing && !_mediaApproved)) return;
    if (_property && manualAddress && _manualResolvedAddress != _manualAddressController.text.trim()) {
      if (!await _resolveManualAddress() || !mounted) return;
    }
    if (_property && _locationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_locationError!)));
      return;
    }
    String? problem;
    if (_editing && widget.edit!.postId.trim().isEmpty) { problem = 'Post ID is missing.'; }
    else if (!_sameAccount) { problem = 'Your session changed. Please sign in again.'; }
    else if (_caption.text.trim().isEmpty && _media.isEmpty && (widget.edit?.media.isEmpty ?? true)) { problem = 'Enter a caption or select media.'; }
    else if (_property && !_editing && (_pin == null || !['available','rented','sold'].contains(_status))) { problem = 'Select a property status and location.'; }
    else if (!_property && _offers && (_from == null || _to == null || _to!.isBefore(_from!))) { problem = 'Select both offer dates in the correct order.'; }
    if (problem != null) { setState(() => _error = problem); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem))); return; }
    setState(() { _busy = true; _error = null; });
    try {
      final edit = widget.edit;
      final body = <String,dynamic>{'is_property_post': _property};
      final text = _caption.text.trim();
      if (edit == null) {
        body['media_files'] = _approvedMediaUrls();
        body['caption'] = text;
        body['show_location'] = _show;
      } else {
        body['post_id'] = edit.postId;
        if (_caption.text != edit.caption) body['caption'] = text;
        if (_editVisibility != 'keep') {
          final selected = _editVisibility == 'show';
          if (edit.showLocation != selected) body['show_location'] = selected;
        }
      }
      if (_property) {
        if (_status != null && (edit == null || _status != edit.propertyStatus)) body['property_status'] = _status;
        if (_pin != null && (edit == null || _pin != edit.location)) { body['latitude'] = _pin!.latitude; body['longitude'] = _pin!.longitude; }
      } else {
        final from = _offers ? _from : null, to = _offers ? _to : null;
        if (edit == null || from != edit.fromTime || to != edit.toTime) {
          body['from_time'] = from == null ? null : _isoIndia(from);
          body['to_time'] = to == null ? null : _isoIndia(to);
        }
      }
      if (edit != null && body.length == 2) { if (mounted) Navigator.of(context).pop(false); return; }
      if (!_sameAccount) throw StateError('Account changed');
      debugPrint("[ORG_COMPOSE] ${edit == null ? 'POST' : 'PUT'} show_location=${body.containsKey('show_location') ? body['show_location'] : 'unchanged'}");
      final result = edit == null ? await DioUtil().post(endpoint, body: body) : await DioUtil().put(endpoint, body: body);
      final count = edit == null ? 'inserted' : 'updated';
      if (result is! Map || result[count] != 1 || result['post_id'] is! String || result['is_property_post'] != _property || result['post_type'] is! int) throw StateError('Compose response not confirmed');
      debugPrint('[ORG_COMPOSE] ${edit == null ? "POST" : "PUT"} confirmed post_type=${result['post_type']} is_property_post=${result['is_property_post']} requested_visibility=${body.containsKey('show_location') ? body['show_location'] : 'unchanged'}');
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      final response = e.response;
      final message = response is Map ? response['message'] : null;
      if (mounted) {
        setState(() => _error = message is String ? message : (e.errorMessage ?? 'Could not save post. Please try again.'));
        final explanation = (message is String ? message : e.errorMessage ?? '').toLowerCase();
        if (_sameAccount && ((response is Map && response['Adult_Content'] == true) ||
            explanation.contains('adult content'))) {
          await AdultContentPop.show(context: context, isCaption: true, isComment: false);
        }
      }
      debugPrint('[ORG_COMPOSE] request failed status=${e.statusCode}');
    } catch (_) { if (mounted) setState(() => _error = 'Could not confirm the post was saved. Check your posts before retrying.'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Color get _cardColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF171717) : const Color(0xFFF6F6F6);
  Color get _outlineColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF2D2D2D) : const Color(0xFFDADADA);
  Color get _mutedColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF999999) : const Color(0xFF666666);

  Widget _tile(IconData icon, String title, String detail, bool value,
      ValueChanged<bool>? change) => Container(
    margin: const EdgeInsets.only(top: 12),
    decoration: BoxDecoration(color: _cardColor,
      border: Border.all(color: _outlineColor), borderRadius: BorderRadius.circular(16)),
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      secondary: Icon(icon, color: green, size: 24),
      title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      subtitle: Text(detail, style: TextStyle(fontSize: 13, color: _mutedColor, height: 1.3)),
      value: value, activeColor: Colors.white, activeTrackColor: green,
      onChanged: change),
  );

  Widget _sectionTitle(String title, String detail) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(detail, style: TextStyle(fontSize: 13, color: _mutedColor)),
      const SizedBox(height: 10),
    ]);

  Widget _statusChip(String value, String label) {
    final selected = _status == value;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(label), selected: selected,
      showCheckmark: true, checkmarkColor: green,
      selectedColor: dark ? const Color(0xFF142F16) : const Color(0xFFE5F6E3),
      backgroundColor: _cardColor,
      labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
        color: selected ? (dark ? green : const Color(0xFF217C1A)) : Theme.of(context).colorScheme.onSurface),
      side: BorderSide(color: selected ? const Color(0xFF286B25) : _outlineColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      onSelected: _busy ? null : (chosen) { if (chosen) setState(() => _status = value); },
    );
  }

  Widget _dateCard(bool start) {
    final value = start ? _from : _to;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: _cardColor, foregroundColor: Theme.of(context).colorScheme.onSurface,
        side: BorderSide(color: value == null ? _outlineColor : green),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      onPressed: _busy ? null : () => _date(start),
      child: Row(children: [Icon(Icons.calendar_today_outlined, color: green, size: 18),
        const SizedBox(width: 8), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(start ? 'Valid from' : 'Valid to', style: TextStyle(fontSize: 12, color: _mutedColor)),
          const SizedBox(height: 3), Text(_day(value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]))]),
    );
  }
  Widget _editVisibilityControl() => DropdownButtonFormField<String>(
    value: _editVisibility,
    isExpanded: true,
    dropdownColor: _cardColor,
    style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
    decoration: const InputDecoration(labelText: 'Show location on this post'),
    items: const [
      DropdownMenuItem(value: 'keep', child: Text('Keep existing setting')),
      DropdownMenuItem(value: 'show', child: Text('Show location')),
      DropdownMenuItem(value: 'hide', child: Text('Hide location')),
    ],
    onChanged: _busy ? null : (value) {
      if (value != null) setState(() => _editVisibility = value);
    },
  );

  Widget _propertyLocationCard() {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    final foreground = Theme.of(context).colorScheme.onSurface;
    final disabled = _busy || _locationBusy || !_property;
    final outline = OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: _outlineColor));
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _cardColor, border: Border.all(color: _outlineColor), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Location', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (!_property)
          TextField(controller: _locationSearchController, readOnly: true,
            maxLines: 2, minLines: 1,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search, size: 18),
              hintText: 'Registered organization address', hintStyle: TextStyle(color: _mutedColor, fontSize: 13),
              enabledBorder: outline, focusedBorder: outline))
        else IgnorePointer(ignoring: disabled, child: apiKey.isEmpty
          ? TextField(controller: _locationSearchController, enabled: !disabled,
              onSubmitted: (value) async {
                if (disabled || value.trim().isEmpty) return;
                setState(() { _resolvingLocation = true; _locationError = null; _manualResolvedAddress = null; manualAddress = false; });
                try {
                  final rows = await locationFromAddress(value.trim()).timeout(const Duration(seconds: 15));
                  if (rows.isEmpty) throw StateError('Address not found.');
                  final point = LatLng(rows.first.latitude, rows.first.longitude);
                  final place = await _indiaPlacemark(point);
                  await _commitLocation(point, _formattedAddress(place));
                } catch (_) { if (mounted) setState(() => _locationError = 'Could not find this address in India.'); }
                finally { if (mounted) setState(() => _resolvingLocation = false); }
              },
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search, size: 18), hintText: 'Search for a place, landmark or address', hintStyle: TextStyle(color: _mutedColor, fontSize: 13), enabledBorder: outline, focusedBorder: outline))
          : GooglePlaceAutoCompleteTextField(
              textEditingController: _locationSearchController, googleAPIKey: apiKey,
              countries: const ['in'], isLatLngRequired: true, isCrossBtnShown: false,
              textStyle: TextStyle(color: foreground, fontSize: 14),
              boxDecoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(9), border: Border.all(color: _outlineColor)),
              inputDecoration: InputDecoration(prefixIcon: Icon(Icons.search, color: _mutedColor, size: 18), hintText: 'Search for a place, landmark or address', hintStyle: TextStyle(color: _mutedColor, fontSize: 13), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 13)),
              itemClick: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              getPlaceDetailWithLatLng: (prediction) {
                if (!mounted || _busy || !_property || _locationBusy) return;
                final lat = double.tryParse(prediction.lat ?? '');
                final lng = double.tryParse(prediction.lng ?? '');
                if (lat != null && lng != null) { _moveToLocation(LatLng(lat,lng), address: prediction.description); }
                else { setState(() => _locationError = 'Could not find the selected location. Please try again.'); }
              },
            )),
        Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: disabled ? null : _fetchCurrentLocation,
          icon: _fetchingLocation ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: green)) : const Icon(Icons.my_location, size: 13, color: green),
          label: Text(_fetchingLocation ? 'Finding location...' : 'Fetch current location', style: const TextStyle(color: green, fontSize: 13)))),
        if (_locationError != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_locationError!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13))),
        if (_editing) _editVisibilityControl() else
          Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Show location on this post', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            Text('Choose whether people can see this location.', style: TextStyle(fontSize: 11, color: _mutedColor)),
          ])), Switch(value: _show, activeTrackColor: green, onChanged: _busy ? null : (value) => setState(() => _show = value))]),
        const SizedBox(height: 8),
        SizedBox(height: 180, width: double.infinity, child: ClipRRect(borderRadius: BorderRadius.circular(9), child: Stack(children: [
          if (_property || _pin != null) Positioned.fill(child: IgnorePointer(ignoring: _busy || _locationBusy, child: GoogleMap(
            initialCameraPosition: CameraPosition(target: _pin ?? const LatLng(12.9716,77.5946), zoom: _pin == null ? 12 : 16),
            onMapCreated: (controller) { if (mounted && _property) _mapController = controller; },
            onTap: _property ? (point) => _moveToLocation(point) : null,
            markers: _pin == null ? {} : {Marker(markerId: const MarkerId('property'), position: _pin!)},
            zoomControlsEnabled: true, myLocationButtonEnabled: false, mapToolbarEnabled: false,
          ))),
          if (_pin == null) Center(child: IgnorePointer(child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: _cardColor.withOpacity(.85), borderRadius: BorderRadius.circular(6)), child: Text(_property ? 'Search or fetch your location to drop a pin' : 'Registered location preview unavailable', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))))),
          if (_property && !_editing) Positioned(right: 8, bottom: 8, child: Material(color: _cardColor, borderRadius: BorderRadius.circular(8), child: IconButton(tooltip: 'Fetch current location', onPressed: disabled ? null : _fetchCurrentLocation, icon: const Icon(Icons.my_location, color: green, size: 18)))),
        ]))),
        const SizedBox(height: 10),
        Row(children: [const Expanded(child: Text('Place not in search? Enter address manually', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))), Switch(value: manualAddress, activeTrackColor: green, onChanged: disabled ? null : (value) => setState(() { manualAddress = value; _manualResolvedAddress = null; _locationError = null; }))]),
        if (manualAddress) ...[
          TextField(controller: _manualAddressController, enabled: !disabled, onChanged: (_) => setState(() => _manualResolvedAddress = null), minLines: 2, maxLines: 4,
            decoration: InputDecoration(hintText: 'Shop, street, area, city', hintStyle: TextStyle(color: _mutedColor, fontSize: 13), enabledBorder: outline, focusedBorder: outline, contentPadding: const EdgeInsets.all(12))),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: disabled ? null : _resolveManualAddress, icon: const Icon(Icons.place_outlined, color: green, size: 14), label: const Text('Find on map', style: TextStyle(color: green, fontSize: 12)))),
        ],
        Text(_property ? 'If not found, search using area and city, or select a location on the map.' : 'Location changes are available for property listings only.', style: TextStyle(color: _mutedColor, fontSize: 10)),
      ]),
    );
  }
  Widget _mediaCounter(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: const Color(0xFF080808), borderRadius: BorderRadius.circular(14)),
    child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 10)));

  void _removeCurrentMedia() {
    if (_media.isEmpty || _busy || _picking || _editing) return;
    setState(() {
      final removed = _media.removeAt(_index.clamp(0, _media.length - 1).toInt());
      _uploaded.remove(removed.path);
      _adultVerdicts.remove(removed.path);
      _index = _media.isEmpty ? 0 : _index.clamp(0, _media.length - 1).toInt();
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _media.isNotEmpty && _mediaController.hasClients) _mediaController.jumpToPage(_index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.edit;
    final count = edit?.media.length ?? _media.length;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PopScope(canPop: !_busy && !_picking, child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: dark ? Colors.black : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leadingWidth: 75,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8, top: 5, bottom: 5),
          child: OutlinedButton(
            onPressed: _busy || _picking ? null : () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: dark ? Colors.white : Colors.black87,
              side: BorderSide(color: dark ? const Color(0xFF303030) : const Color(0xFFDADADA)),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            child: const Text('Cancel'),
          ),
        ),
        title: Text(_editing ? 'Edit Post' : 'Create Post',
          style: TextStyle(color: dark ? Colors.white : Colors.black87,
            fontSize: 14, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 5, bottom: 5),
            child: TextButton(
              onPressed: _busy || _picking || _locationBusy || (!_editing && !_mediaApproved) ? null : _submit,
              style: TextButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.black,
                disabledBackgroundColor: dark ? const Color(0xFF232323) : const Color(0xFFE5E5E5),
                disabledForegroundColor: Colors.grey,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              child: Text(_checkingMedia ? 'Checking…' : _busy ? 'Saving…' : _editing ? 'Update' : 'Publish'),
            ),
          ),
        ],
      ),
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_busy) const LinearProgressIndicator(color: green),
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        Container(
          color: dark ? const Color(0xFF141414) : const Color(0xFFF5F5F5),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(children: [
            if (count == 0) ...[
              Container(width: 52, height: 52, decoration: BoxDecoration(
                shape: BoxShape.circle, border: Border.all(color: dark ? Colors.white : Colors.black87)),
                child: const Icon(Icons.image_outlined, size: 24)),
              const SizedBox(height: 14),
              const Text('Add photos or videos', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Optional · up to 5 photos or 1 video', style: TextStyle(color: _mutedColor, fontSize: 13)),
              const SizedBox(height: 12),
              if (!_editing) Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                ElevatedButton.icon(onPressed: _busy || _picking ? null : () => _pick(false),
                  icon: const Icon(Icons.grid_view_rounded, size: 14),
                  label: const Text('Select from gallery', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: green, foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12))),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: _busy || _picking ? null : () => _pick(true),
                  style: OutlinedButton.styleFrom(foregroundColor: dark ? Colors.white : Colors.black87,
                    side: BorderSide(color: _outlineColor), padding: const EdgeInsets.all(10),
                    minimumSize: const Size(38, 38), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7))),
                  child: const Icon(Icons.camera_alt_outlined, size: 16)),
              ]),
              Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(right: 12), child: _mediaCounter('0/5'))),
            ] else ...[
              if (_busy && _video) const SizedBox(height: 260, child: Center(child: Text('Saving video…')))
              else SizedBox(height: 260, child: Stack(fit: StackFit.expand, children: [
                PageView.builder(controller: _mediaController, itemCount: count,
                  onPageChanged: (i) => setState(() => _index = i), itemBuilder: (_, i) {
                    if (edit != null) {
                      final url = edit.media[i];
                      return Uri.tryParse(url)?.path.toLowerCase().endsWith('.mp4') == true
                        ? _ComposeVideo(key: ValueKey(url), source: url, local: false)
                        : Image.network(url, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
                    }
                    final file = _media[i];
                    return file.extension?.toLowerCase() == 'mp4'
                      ? _ComposeVideo(key: ValueKey(file.path), source: file.path!, local: true)
                      : Image.file(File(file.path!), key: ValueKey(file.path), fit: BoxFit.contain);
                  }),
                if (!_editing) Positioned(top: 8, right: 8, child: IconButton(
                  tooltip: 'Remove selected media', onPressed: _busy || _picking ? null : _removeCurrentMedia,
                  icon: const Icon(Icons.close, color: Colors.white),
                  style: IconButton.styleFrom(backgroundColor: Colors.black54))),
                if (!_editing && _adultVerdicts[_media[_index.clamp(0, _media.length - 1).toInt()].path] == true)
                  Positioned(bottom: 8, left: 10, child: _mediaCounter('Inappropriate content')),
                Positioned(bottom: 8, right: 10, child: _mediaCounter('${(_index + 1).clamp(1, count)}/$count')),
              ])),
              if (count > 1) Padding(padding: const EdgeInsets.only(top: 8), child: Row(
                mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (int i = 0; i < count; i++) Semantics(button: true, selected: i == _index,
                    label: 'Show media ${i + 1} of $count', child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () { if (_mediaController.hasClients) _mediaController.animateToPage(i, duration: const Duration(milliseconds: 220), curve: Curves.easeOut); },
                      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                        child: Container(width: i == _index ? 18 : 7, height: 7, decoration: BoxDecoration(
                          color: i == _index ? green : Colors.grey, borderRadius: BorderRadius.circular(8))))))
                ])),
              if (!_editing) Padding(padding: const EdgeInsets.fromLTRB(12, 2, 12, 2), child: Row(
                mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text('$count/${_video ? 1 : 5}', style: TextStyle(color: _mutedColor, fontSize: 12)),
                  const SizedBox(width: 8),
                  IconButton(tooltip: 'Add from gallery', onPressed: _busy || _picking || _video || count >= 5 ? null : () => _pick(false),
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 22),
                    style: IconButton.styleFrom(foregroundColor: green, disabledForegroundColor: Colors.grey, backgroundColor: _cardColor)),
                  const SizedBox(width: 4),
                  IconButton(tooltip: 'Take a photo', onPressed: _busy || _picking || _video || count >= 5 ? null : () => _pick(true),
                    icon: const Icon(Icons.camera_alt_outlined, size: 22),
                    style: IconButton.styleFrom(foregroundColor: green, disabledForegroundColor: Colors.grey, backgroundColor: _cardColor)),
                ])),
            ],
            if (_picking) const LinearProgressIndicator(color: green),
            if (_checkingMedia)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text('Uploading and checking media…', textAlign: TextAlign.center),
              )
            else if (!_editing && _hasBlockedMedia)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                child: Text('Remove the flagged media to publish.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            if (!_editing && !_picking && _hasUncheckedMedia)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Flexible(child: Text('Media check incomplete.')),
                TextButton(onPressed: _busy ? null : _retryMediaChecks, child: const Text('Retry')),
              ]),
          ]),
        ),
        const SizedBox(height: 18), Row(children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: ImageLoader.profileAvatar(widget.photo, width: 44, height: 44)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: const TextStyle(fontWeight: FontWeight.bold)), const Text('Public')]))]),
        const SizedBox(height: 12), TextField(controller: _caption, enabled: !_busy, maxLength: 2200, minLines: 3, maxLines: 6, decoration: InputDecoration(hintText: 'Write about your product to make us to reach to people', filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
        if (!_property) const Text('We read the caption to tag this post automatically'),
        _tile(Icons.home_outlined, 'This is a property listing',
          _property ? 'Carries a status and its own address, and no offer dates.' : 'Turn this on for a flat, house or shop you are listing.',
          _property, _busy || _editing || _locationBusy ? null : (v) => setState(() {
            _property = v;
            _mapController = null;
            _locationError = null;
          })),
        if (_property) ...[
          const SizedBox(height: 16),
          _sectionTitle('Property Status', 'Buyers and tenants filter the feed by this.'),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _statusChip('available', 'Available'),
            _statusChip('rented', 'Rented'),
            _statusChip('sold', 'Sold'),
          ]),
          const SizedBox(height: 12),
          _propertyLocationCard(),
        ],
        if (!_property)
          if (_editing)
            Padding(padding: const EdgeInsets.only(top: 12), child: _propertyLocationCard())
          else _tile(Icons.location_on_outlined, 'Show location on this post', 'Posted from your registered address${widget.registeredAddress == null ? "." : ": ${widget.registeredAddress}"}', _show, _busy ? null : (v) => setState(() => _show = v)),
        if (!_property) ...[
          _tile(Icons.calendar_today_outlined, 'Offers and Events', 'Add a valid-from and valid-to date',
            _offers, _busy ? null : (v) => setState(() => _offers = v)),
          if (_offers) ...[
            const SizedBox(height: 16),
            _sectionTitle('Offer Timeline', 'Choose when your offer or event is valid.'),
            Row(children: [Expanded(child: _dateCard(true)), const SizedBox(width: 8), Expanded(child: _dateCard(false))]),
          ],
        ],
      ])))));
  }
}

class _ComposeVideo extends StatefulWidget {
  const _ComposeVideo({super.key, required this.source, required this.local});
  final String source; final bool local;
  @override State<_ComposeVideo> createState() => _ComposeVideoState();
}
class _ComposeVideoState extends State<_ComposeVideo> {
  late final VideoPlayerController _controller;
  bool _failed = false;
  @override void initState() { super.initState(); _controller = widget.local ? VideoPlayerController.file(File(widget.source)) : VideoPlayerController.networkUrl(Uri.parse(widget.source)); _init(); }
  Future<void> _init() async { try { await _controller.initialize(); if (mounted) setState(() {}); } catch (_) { if (mounted) setState(() => _failed = true); } }
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => _failed ? const Center(child: Text('Video preview unavailable')) : !_controller.value.isInitialized ? const Center(child: CircularProgressIndicator()) : Column(children: [Expanded(child: Center(child: AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller)))), VideoProgressIndicator(_controller, allowScrubbing: true), IconButton(onPressed: () async { if (_controller.value.isPlaying) { await _controller.pause(); } else { await _controller.play(); } if (mounted) setState(() {}); }, icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow))]);
}

