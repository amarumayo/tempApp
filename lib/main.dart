import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';


class SensorReading {
    final String sensorId;
    final double tempC;
    SensorReading({required this.sensorId, required this.tempC});
}
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Home Temperature App',
      theme: ThemeData(
        
        colorScheme: .fromSeed(seedColor: Colors.deepOrange),
      ),
      home: const MyHomePage(title: 'Home Temperature'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {

  Map<String, SensorReading> _readingsById = {};
  bool _isFahrenheit = false;
  bool _isLoading = true;
  String? _errorMessage;
  DateTime? _lastUpdated;
  
  String _formatTemperature(String sensorId) {
    if (_isLoading) return 'Loading...';
    if (_errorMessage != null) return _errorMessage!;
    
    final double? tempC = _readingsById[sensorId]?.tempC;
    if (tempC == null) return '--';

    if (_isFahrenheit) {
      final double tempF = (tempC * 9 / 5) + 32;
      return "${tempF.toStringAsFixed(1)} °F";
    } else {
      return "${tempC.toStringAsFixed(1)} °C";
    }
  }

  String _formatLastUpdated() {
    if (_lastUpdated == null) return 'Last updated: Never';
    final dt = _lastUpdated!;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    final second = dt.second.toString().padLeft(2, '0');
    return 'Last updated: $hour: $minute: $second';
  }

  Future<void> _loadTemperature() async {
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });    

    try {
      final response = await http.get(
        Uri.parse("http://100.78.154.36:5000/temperature"),
      );

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
     
      final Map<String, dynamic> data = jsonDecode(response.body);
      
      // test data for 2 sensors
      // const String mockJson = '''
      // {
      //   "sensors": [
      //     {"sensor_id": "inside", "temp_c": 89.5, "timestamp": "2026-12-09T10:00:00Z"},
      //     {"sensor_id": "outside", "temp_c": 3.2, "timestamp": "2026-12-09T10:00:00Z"}
      //   ]
      // }
      // ''';
      // // Decode the JSON text into a String-keyed map.
      // final Map<String, dynamic> data = jsonDecode(mockJson) as Map<String, dynamic>;

      // Extract the raw 'sensors' JSON array as a List.      
      final List<dynamic> sensors = data['sensors'] as List<dynamic>;
            
      // Create an empty typed list to collect parsed SensorReading objects.
      final List<SensorReading> readings =[];

      // Loop through each raw sensor object in the JSON array.
      for (final item in sensors) {
        final Map<String, dynamic> entry = item as Map<String, dynamic>;
        
        // Construct a strongly typed SensorReading from the map fields.
        final reading = SensorReading(
          sensorId: entry['sensor_id'] as String, 
          tempC: (entry['temp_c'] as num).toDouble(),
        );

        // Add the parsed object to our typed list.
        readings.add(reading);
      }
      // Index the list into a map keyed by sensorId (e.g., "inside", "outside") for fast lookup.
      final Map<String, SensorReading> readingsById = {
        for (final reading in readings) reading.sensorId: reading,
      };
      // debugPrint('readingsById keys: ${readingsById.keys.toList()}');
      // debugPrint('inside tempC: ${readingsById['inside']?.tempC}');
      // debugPrint('outside tempC: ${readingsById['outside']?.tempC}');

      setState(() {
        _readingsById = readingsById;
      });
      
      if (!mounted) return;
      setState(() {
        _readingsById = readingsById;
        _lastUpdated = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'failed to load';
        _isLoading = false;
      });
    }    
  }

  @override
  void initState() {
    super.initState();
    _loadTemperature();
  }
  
  @override
  Widget build(BuildContext context) {
    // Scaffold provides the standard page structure: top bar, body, and floating button.
    return Scaffold(
      appBar: AppBar(
        // Top navigation / title bar
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
              
      // Main screen content, centered both horizontally and vertically
      body: RefreshIndicator(
        onRefresh: _loadTemperature, 
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(), 
          children: [
            // dynamic spacing
            SizedBox(
              height:MediaQuery.of(context).size.height * 0.75,
              
              child: Center(        
              
              // Column stacks child widgets vertically down the screen
                child: Column(
                  // Column is also a layout widget. It takes a list of children and
                  // arranges them vertically. By default, it sizes itself to fit its
                  // children horizontally, and tries to be as tall as its parent.
                            
                  mainAxisAlignment: .center,
                  children: [
                    // Inside sensor readout                    
                    const Text('Inside Temperature'),
                    const SizedBox(height: 8),
                    Text(
                      _formatTemperature('inside'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),

                    const SizedBox(height: 16),
                    const Text('Outside Temperature'),
                    const SizedBox(height: 8),
                    Text(
                      _formatTemperature('outside'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),

                    // Vertical spacing above the unit toggle row
                    const SizedBox(height: 20), 
                    
                    // Horizontal row holding the °C label, toggle switch, and °F label
                    Row(
                      // Shrink row width to fit its children instead of taking full screen width
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('°C'),

                        // Switch toggles between Celsius and Fahrenheit
                        Switch(
                          value: _isFahrenheit,
                          onChanged: (bool value) {
                            setState(() {
                              _isFahrenheit = value;                      
                            });
                          }
                        ),
                        const Text('°F')
                      ],
                    ),
                    const SizedBox(height: 12), 
                    // display last updated info
                    Text(
                      _formatLastUpdated(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        )
      )
    );
  }
}
