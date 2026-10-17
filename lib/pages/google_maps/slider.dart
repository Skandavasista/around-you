import 'package:flutter/material.dart';

class RangeSelectorScreen extends StatefulWidget {
  const RangeSelectorScreen({super.key});

  @override
  State<RangeSelectorScreen> createState() => _RangeSelectorScreenState();
}

class _RangeSelectorScreenState extends State<RangeSelectorScreen> {
  final ValueNotifier<double> _currentRange = ValueNotifier(15);

  bool _showOnlyFollowed = true;
  bool _showMostBlogged = false;

  late double _screenWidth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _screenWidth = MediaQuery.of(context).size.width;
  }

  @override
  void dispose() {
    _currentRange.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Title
                  const Text(
                    "Range",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  /// Subtitle
                  ValueListenableBuilder<double>(
                    valueListenable: _currentRange,
                    builder: (_, value, __) {
                      return Text(
                        "Upto ${value.toInt()} kilometers away",
                        style: TextStyle(color: Colors.grey[600]),
                      );
                    },
                  ),

                  /// Slider + Pin
                  ValueListenableBuilder<double>(
                    valueListenable: _currentRange,
                    builder: (context, value, _) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 40),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: Colors.green,
                                  inactiveTrackColor: Colors.green[100],
                                  thumbColor: Colors.green,
                                  overlayColor: Colors.green.withOpacity(0.2),
                                  trackHeight: 4,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 10,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 20,
                                  ),
                                  tickMarkShape:
                                      const RoundSliderTickMarkShape(),
                                  activeTickMarkColor: Colors.green,
                                  inactiveTickMarkColor: Colors.green[100],
                                ),
                                child: Slider(
                                  value: value,
                                  min: 0,
                                  max: 20,
                                  label: value.round().toString(),

                                  // smooth movement
                                  onChanged: (v) => _currentRange.value = v,

                                  // snap ONLY when user releases
                                  onChangeEnd: (v) {
                                    final snapped = (v / 5).round() * 5;
                                    _currentRange.value = snapped.toDouble();
                                  },
                                ),
                              ),
                            ],
                          ),

                          /// Pin Icon (unchanged behaviour)
                          Positioned(
                            top: 0,
                            left: 30 + ((value / 20) * _screenWidth - 60),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.place,
                                  size: 30,
                                  color: Colors.green,
                                ),
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: const BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  /// Toggle 1
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("show posts only from followed bloggers"),
                      Switch(
                        value: _showOnlyFollowed,
                        activeColor: Colors.white,
                        activeTrackColor: Colors.green,
                        onChanged: (value) {
                          setState(() {
                            _showOnlyFollowed = value;
                          });
                        },
                      ),
                    ],
                  ),

                  /// Toggle 2
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("show Most Blogged Spot"),
                      Checkbox(
                        value: _showMostBlogged,
                        activeColor: Colors.green,
                        onChanged: (value) {
                          setState(() {
                            _showMostBlogged = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      /// Circular Badge on top-right
      floatingActionButton: ValueListenableBuilder<double>(
        valueListenable: _currentRange,
        builder: (_, value, __) {
          return Container(
            margin: const EdgeInsets.only(top: 40),
            padding: const EdgeInsets.all(15),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
            ),
            child: Text(
              value.toInt().toString(),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
    );
  }
}
