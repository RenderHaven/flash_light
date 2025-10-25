import 'package:flutter/material.dart';
import 'package:rive/rive.dart';
import 'package:torch_light/torch_light.dart';

class IOSFlashlightScreen extends StatefulWidget {
  const IOSFlashlightScreen({super.key});

  @override
  State<IOSFlashlightScreen> createState() => _IOSFlashlightScreenState();
}

class _IOSFlashlightScreenState extends State<IOSFlashlightScreen>
    with TickerProviderStateMixin {
  static const String riveFilePath = 'assets/ios_flashlight.riv';
  static const String yCoordinateInput = 'y-coordinate';
  static const String brightnessInput = 'brightness';
  static const String switchInput = 'switch';
  static const String triggerInput = 'Trigger';

  File? _riveFile;
  late RiveWidgetController _controller;
  ViewModelInstance? _viewModelInstance;

  ViewModelInstanceNumber? _yCoordinate;
  ViewModelInstanceNumber? _brightness;
  ViewModelInstanceBoolean? _switch;
  ViewModelInstanceTrigger? _trigger;

  bool _isLoading = true;
  String? _error;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _loadRiveFile();
  }

  Future<void> _loadRiveFile() async {
    try {
      final file = await File.asset(riveFilePath, riveFactory: Factory.rive);
      if (file == null) {
        debugPrint("✅ Rive loaded successfully with data bindings");
        return;
      }
      _riveFile = file;
      _controller = RiveWidgetController(file);

      _viewModelInstance = _controller.dataBind(DataBind.auto());

      _yCoordinate = _viewModelInstance?.number(yCoordinateInput);
      _brightness = _viewModelInstance?.number(brightnessInput);
      _switch = _viewModelInstance?.boolean(switchInput);
      _trigger = _viewModelInstance?.trigger(triggerInput);

      _yCoordinate?.value = 190.0;
      _brightness?.value = 50.0;
      _switch?.value = false;

      //Importent
      _switch?.addListener(_handleSwitchChange);

      _brightness?.addListener(_handleBrightnessChange);

      setState(() => _isLoading = false);
      debugPrint("✅ Rive loaded successfully");
    } catch (e) {
      debugPrint("❌ Error loading Rive: $e");
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _fireTrigger() {
    _trigger?.trigger();
    // _switch.call(0);
  }

  void _handleSwitchChange(bool newValue) async {
    debugPrint("🔄 Rive switch changed: $newValue");
    try {
      if (newValue) {
        await TorchLight.enableTorch();
        debugPrint("🔦 Torch turned ON");
      } else {
        await TorchLight.disableTorch();
        debugPrint("💡 Torch turned OFF");
      }
    } catch (e) {
      debugPrint("⚠️ Torch control error: $e");
    }
  }

  void _handleBrightnessChange(double newValue) async {
    debugPrint("💡 Brightness changed: $newValue");
    try {
      // Real brightness control is not widely supported
      // But you can simulate via short pulses or keep torch on
      if (_switch?.value == true) {
        // Optionally simulate brightness pulsing
        if (newValue < 10) {
          await TorchLight.disableTorch();
          await Future.delayed(const Duration(milliseconds: 100));
          await TorchLight.enableTorch();
        }
      }
    } catch (e) {
      debugPrint("⚠️ Brightness change not supported: $e");
    }
  }

  // void _updateYPosition(double deltaY) {
  //   if (_yCoordinate == null || _brightness == null || !_switch!.value) return;

  //   double newY = (_yCoordinate!.value - deltaY).clamp(70.0, 310.0);
  //   _yCoordinate!.value = newY;

  //   double brightness = ((newY - 190.0).abs() / 120.0).clamp(0, 1) * 100;
  //   _brightness!.value = brightness;

  //   setState(() {});
  // }

  void _updateBrightness(double deltaY) {
    if (_brightness == null || !_switch!.value) return;

    // Invert deltaY (drag up = negative → increase brightness)
    double newBrightness = _brightness!.value - deltaY * 0.5;

    // Clamp between 1% and 100%
    newBrightness = newBrightness.clamp(1, 100);

    // Only update if there's an actual change
    if ((newBrightness - _brightness!.value).abs() > 0.5) {
      _brightness!.value = newBrightness;

      setState(() {});
    }
  }

  double? _lastDragY;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Flashlight',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator(color: Color(0xFF00D4FF))
            : _error != null
            ? _buildErrorView()
            : _riveFile == null
            ? const Text(
                'No Rive file loaded',
                style: TextStyle(color: Colors.white),
              )
            : _buildInteractiveRive(),
      ),
    );
  }

  Widget _buildErrorView() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 64),
          const SizedBox(height: 16),
          const Text(
            'Failed to load animation',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? '',
            style: const TextStyle(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _loadRiveFile,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00D4FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Retry',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveRive() {
    return Column(
      children: [
        const SizedBox(height: 20),
        // Brightness percentage display
        Column(
          children: [
            const Text(
              'Brightness',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                // Show OFF if switch is false
                final displayText = (_switch != null && !_switch!.value)
                    ? 'OFF'
                    : "${_brightness!.value.toStringAsFixed(0)}%";

                return Text(
                  displayText,
                  style: TextStyle(
                    color: (_switch != null && !_switch!.value)
                        ? Colors.redAccent
                        : Color.lerp(
                            const Color(0xFF00D4FF),
                            const Color(0xFF00F0FF),
                            (_pulseController.value * 0.3).clamp(0, 1),
                          ),
                    fontSize: 56,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 2,
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 30),
        // Rive animation with enhanced gesture handling
        Expanded(
          child: GestureDetector(
            onTap: _fireTrigger,
            onVerticalDragStart: (details) =>
                _lastDragY = details.globalPosition.dy,
            onVerticalDragUpdate: (details) {
              if (_lastDragY != null) {
                double delta = details.globalPosition.dy - _lastDragY!;
                _updateBrightness(delta);
                _lastDragY = details.globalPosition.dy;
              }
            },
            onVerticalDragEnd: (_) => _lastDragY = null,
            child: SizedBox(
              height: 400,
              width: 400,
              child: RiveWidget(controller: _controller),
            ),
          ),
        ),
        // Bottom hint text
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            children: [
              Text(
                'Drag to adjust • Tap to strobe',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _controller.dispose();
    _viewModelInstance?.dispose();
    _yCoordinate?.dispose();
    _brightness?.dispose();
    _switch?.dispose();
    _trigger?.dispose();
    super.dispose();
  }
}
