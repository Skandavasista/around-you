import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

/// Four screenshot-matched creation layouts. Wire callbacks to CreatePostCubit.
enum AroundShareType { post, whatsNew, help, memory }

class AroundYouShareFormScreen extends StatefulWidget {
  final AroundShareType type;
  final String username;
  final String? profileImageUrl;
  final VoidCallback? onGallery;
  final VoidCallback? onCamera;
  final VoidCallback? onPublish;
  final ValueChanged<String>? onCaptionChanged;
  final ValueChanged<String>? onCategoryChanged;
  final ValueChanged<String>? onEmergencyTypeChanged;
  final ValueChanged<String>? onMoodChanged;
  final ValueChanged<bool>? onStatusChanged;
  final ValueChanged<bool>? onManualAddressChanged;
  final VoidCallback? onFetchLocation;
  final Widget? mediaPreview;
  final Widget? locationSearch;
  final Widget? mapPicker;
  final int mediaCount;
  final bool publishing;

  const AroundYouShareFormScreen({super.key, required this.type,
    required this.username, this.profileImageUrl, this.onGallery, this.onCamera,
    this.onPublish, this.onCaptionChanged, this.onCategoryChanged,
    this.onEmergencyTypeChanged, this.onMoodChanged, this.onStatusChanged,
    this.onManualAddressChanged, this.onFetchLocation, this.mediaPreview,
    this.locationSearch, this.mapPicker, this.mediaCount = 0,
    this.publishing = false});

  @override
  State<AroundYouShareFormScreen> createState() => _AroundYouShareFormScreenState();
}

class _AroundYouShareFormScreenState extends State<AroundYouShareFormScreen> {
  static const green = Color(0xFF2EB92D);
  static const panel = Color(0xFF141414);
  static const border = Color(0xFF292929);
  final caption = TextEditingController();
  String helpKind = 'Emergency';
  String emergencyType = '';
  String mood = '';
  bool active = true;
  bool manualAddress = false;

  String get heading => switch (widget.type) {
    AroundShareType.post => 'Share a Post',
    AroundShareType.whatsNew => "What's New",
    AroundShareType.help => 'Need Help',
    AroundShareType.memory => 'Share a Memory',
  };

  String get hint => switch (widget.type) {
    AroundShareType.post => 'Write a caption...',
    AroundShareType.whatsNew => 'Write about your event, offer, new arrival or promotion...',
    AroundShareType.help => 'Describe what happened and how people can help...',
    AroundShareType.memory => 'Tell the story behind this moment...',
  };

  @override
  void dispose() { caption.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final isPost = widget.type == AroundShareType.post;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        leadingWidth: 75,
        leading: Padding(padding: const EdgeInsets.only(left: 8, top: 5, bottom: 5),
          child: OutlinedButton(onPressed: () => Navigator.maybePop(context),
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero,
              side: const BorderSide(color: border), shape: const StadiumBorder()),
            child: const Text('Cancel', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))),
        title: Text(heading, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        actions: [Padding(padding: const EdgeInsets.only(right: 8, top: 5, bottom: 5),
          child: TextButton(onPressed: widget.publishing ? null : widget.onPublish,
            style: TextButton.styleFrom(backgroundColor: const Color(0xFF232323),
              shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 18)),
            child: Text(widget.publishing ? 'Publishing' : 'Publish',
              style: TextStyle(color: widget.onPublish == null ? Colors.grey : Colors.white,
                fontSize: 11, fontWeight: FontWeight.w700))))],
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _mediaArea(isPost),
          _profileAndCaption(),
          if (widget.type == AroundShareType.help) _helpFields(),
          if (widget.type == AroundShareType.memory) _moodPicker(),
          if (!isPost) _locationCard(),
          const SizedBox(height: 48),
        ]),
      ),
    );
  }

  Widget _mediaArea(bool isPost) => Container(
    height: 260, color: const Color(0xFF101010),
    child: widget.mediaPreview ?? Stack(children: [
      Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(
          shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1)),
          child: const Icon(Icons.image_outlined, color: Colors.white, size: 24)),
        const SizedBox(height: 14),
        Text(isPost ? 'Add photos, videos or a reel' : 'Add photos or videos',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 4),
        Text(isPost ? 'Optional · up to 5 photos, videos or a reel' : 'Optional · up to 5 photos or videos',
          style: const TextStyle(color: Color(0xFFB5B5C1), fontSize: 11)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          ElevatedButton.icon(onPressed: widget.onGallery,
            icon: const Icon(Icons.grid_view_rounded, size: 14),
            label: const Text('Select from gallery', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.black,
              disabledBackgroundColor: green,
              disabledForegroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12))),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: widget.onCamera,
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white,
              side: const BorderSide(color: border), padding: const EdgeInsets.all(10),
              minimumSize: const Size(38, 38),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7))),
            child: const Icon(Icons.camera_alt_outlined, size: 16)),
        ]),
      ])),
      Positioned(bottom: 8, right: 10, child: _counter('${widget.mediaCount}/5')),
    ]),
  );

  Widget _counter(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: const Color(0xFF080808), borderRadius: BorderRadius.circular(14)),
    child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 10)));

  Widget _profileAndCaption() => Padding(padding: const EdgeInsets.fromLTRB(12, 13, 12, 5),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(radius: 15, child: ClipOval(child: ImageLoader.profileAvatar(widget.profileImageUrl, width: 30, height: 30))),
        const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Flexible(child: Text(widget.username,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
          const SizedBox(width: 8), const Icon(Icons.language, color: Colors.white70, size: 12),
          const SizedBox(width: 3), const Text('Public', style: TextStyle(color: Colors.white70, fontSize: 11))]),
        TextField(controller: caption, maxLength: 2200, minLines: 3, maxLines: 6,
          onChanged: (v) { setState(() {}); widget.onCaptionChanged?.call(v); },
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(hintText: hint, border: InputBorder.none,
            counterText: '', hintStyle: const TextStyle(color: Color(0xFF777780), fontSize: 13))),
        Align(alignment: Alignment.centerRight, child: Text('${caption.text.length}/2200',
          style: const TextStyle(color: Colors.grey, fontSize: 10))),
      ])),
    ]));

  Widget _helpFields() => Padding(padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('What do you need help with?', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [Expanded(child: _helpButton('Emergency', Icons.warning_amber_rounded)),
        const SizedBox(width: 8), Expanded(child: _helpButton('Lost and Found', Icons.person_search_outlined))]),
      const SizedBox(height: 10),
      Material(
        color: panel,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _showEmergencyTypeSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
            child: Row(children: [
              Expanded(child: Row(children: [
                Flexible(child: Text(
                  emergencyType.isEmpty ? 'Choose emergency type' : emergencyType,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  overflow: TextOverflow.ellipsis,
                )),
                if (emergencyType.isEmpty) ...[
                  const SizedBox(width: 12),
                  const Text('Optional', style: TextStyle(color: Colors.white54, fontSize: 10)),
                ],
              ])),
              const Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 20),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: panel, border: Border.all(color: border), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Row(children: [const Text('Status:', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            const Spacer(), Text(active ? 'Active' : 'Inactive', style: const TextStyle(color: Colors.white, fontSize: 12)),
            Switch(value: active, activeColor: Colors.white, activeTrackColor: green,
              onChanged: (v) { setState(() => active = v); widget.onStatusChanged?.call(v); })]),
          Container(width: double.infinity, padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF35280E), borderRadius: BorderRadius.circular(8)),
            child: const Text('After 30 days it will be marked as inactive. You have to update it to continue or close it once you’re done with this post.',
              style: TextStyle(color: Color(0xFFFFC44A), fontSize: 11))),
        ])),
    ]));

  static const List<String> _emergencyTypes = [
    'Skip',
    'Medical Emergencies',
    'Blood-Related Emergencies',
    'Fire Accidents',
    'Road Accidents',
    'Road Closures',
    'Natural Disasters',
    'Gas Leaks and Chemical Hazards',
    'Crime or Public Safety Threats',
    'Utility or Infrastructure Failures',
    'Public Health Emergencies',
    'Others',
  ];

  Future<void> _showEmergencyTypeSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF141414),
      barrierColor: Colors.black.withValues(alpha: 0.72),
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.78,
        child: Column(children: [
          const SizedBox(height: 8),
          Container(width: 34, height: 4,
            decoration: BoxDecoration(color: const Color(0xFF454545),
              borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Align(alignment: Alignment.centerLeft,
              child: Text('Emergency type',
                style: TextStyle(color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w800))),
          ),
          const SizedBox(height: 6),
          Expanded(child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            itemCount: _emergencyTypes.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1, thickness: 0.6, color: Color(0xFF282828)),
            itemBuilder: (_, index) {
              final option = _emergencyTypes[index];
              final checked = option == (emergencyType.isEmpty ? 'Skip' : emergencyType);
              return InkWell(
                onTap: () => Navigator.of(sheetContext).pop(option),
                child: SizedBox(height: 42, child: Row(children: [
                  Expanded(child: Text(option,
                    style: const TextStyle(color: Colors.white,
                      fontSize: 11, fontWeight: FontWeight.w600))),
                  if (checked) const Icon(Icons.check, color: green, size: 18),
                ])),
              );
            },
          )),
          SizedBox(height: MediaQuery.of(sheetContext).padding.bottom + 8),
        ]),
      ),
    );
    if (!mounted || selected == null) return;
    final value = selected == 'Skip' ? '' : selected;
    setState(() => emergencyType = value);
    widget.onEmergencyTypeChanged?.call(value);
  }

  Widget _helpButton(String name, IconData icon) {
    final selected = helpKind == name;
    return OutlinedButton.icon(onPressed: () {setState(() => helpKind = name); widget.onCategoryChanged?.call(name);},
      icon: Icon(icon, size: 16, color: selected ? const Color(0xFFFFA21A) : Colors.white),
      label: Text(name, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
        color: selected ? const Color(0xFFFFA21A) : Colors.white)),
      style: OutlinedButton.styleFrom(backgroundColor: selected ? const Color(0xFF2A1905) : panel,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        side: BorderSide(color: selected ? const Color(0xFFFFA21A) : border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))));
  }

  Widget _moodPicker() => Padding(padding: const EdgeInsets.fromLTRB(12, 20, 12, 4),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Mood', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      const SizedBox(height: 9),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: ['😀', '😞', '😨', '😡', '🤮', '😯'].map((emoji) => GestureDetector(
          onTap: () {setState(() => mood = emoji); widget.onMoodChanged?.call(emoji);},
          child: Container(width: 39, height: 39, alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: panel,
              border: Border.all(color: mood == emoji ? green : border, width: mood == emoji ? 2 : 1)),
            child: Text(emoji, style: const TextStyle(fontSize: 19))))).toList()),
    ]));

  Widget _locationCard() => Container(margin: const EdgeInsets.fromLTRB(12, 16, 12, 0),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFF101010),
      border: Border.all(color: border), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Location', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      widget.locationSearch ?? TextField(style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 19),
          hintText: 'Search place (e.g. Mysore Palace, Mysuru)',
          hintStyle: const TextStyle(color: Colors.white54, fontSize: 11),
          filled: true, fillColor: panel, enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: border)))),
      Align(alignment: Alignment.centerRight,
        child: TextButton.icon(onPressed: widget.onFetchLocation,
          icon: const Icon(Icons.my_location, size: 13, color: green),
          label: const Text('Fetch current location', style: TextStyle(color: green, fontSize: 11)))),
      Row(children: [const Expanded(child: Text('Place not in search? Enter address manually',
        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
        Switch(value: manualAddress, activeTrackColor: green,
          onChanged: (v) {setState(() => manualAddress = v); widget.onManualAddressChanged?.call(v);})]),
      if (manualAddress) const Padding(padding: EdgeInsets.only(bottom: 10),
        child: TextField(style: TextStyle(color: Colors.white),
          decoration: InputDecoration(hintText: 'Enter full address',
            hintStyle: TextStyle(color: Colors.white54, fontSize: 11)))),
      const Text('If not found, search using area and city, or type the address and mention the place name in the caption.',
        style: TextStyle(color: Color(0xFF898991), fontSize: 10)),
      const SizedBox(height: 12),
      SizedBox(height: 160, width: double.infinity,
        child: ClipRRect(borderRadius: BorderRadius.circular(9),
          child: widget.mapPicker ?? Container(color: const Color(0xFF192025),
            alignment: Alignment.center,
            child: const Text('Connect existing GoogleMapsScreen here',
              style: TextStyle(color: Colors.white54, fontSize: 11))))),
    ]));
}
