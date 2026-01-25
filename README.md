# 🚌 Transport Management System

A Flutter-based school transport management application with NFC-based attendance tracking, real-time GPS monitoring, and offline-first architecture.

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Technology Stack](#technology-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [App Flavors](#app-flavors)
- [API Documentation](#api-documentation)
- [Database Schema](#database-schema)
- [MQTT Integration](#mqtt-integration)
- [User Guide](#user-guide)
- [Development](#development)
- [Known Issues](#known-issues)
- [Contributing](#contributing)
- [**Student Attendance & NFC**](#student-attendance--nfc)

---

## 🎯 Overview

This application is a comprehensive transport management solution designed for schools to track student attendance on school buses using NFC technology. It provides real-time GPS tracking, offline-first data storage, and seamless synchronization with cloud services via MQTT.

### Key Highlights

- **NFC-Based Attendance**: Students tap NFC cards to mark entry/exit
- **Real-Time GPS Tracking**: Continuous location monitoring with background service
- **Offline-First**: Works without internet, syncs when connected
- **Multi-Tenant**: Supports 10 different school clients (white-label)
- **AWS IoT Integration**: Real-time data sync via MQTT over TLS

---

## ✨ Features

### Core Features

- ✅ **User Authentication** - School-specific login with credential validation
- ✅ **Trip Management** - Start/stop bus trips with trip type selection
- ✅ **NFC Attendance Marking** - Tap-and-go student attendance (entry/exit)
- ✅ **GPS Tracking** - Real-time location monitoring (foreground + background)
- ✅ **Offline Support** - Local Hive database with automatic sync
- ✅ **Duplicate Prevention** - Smart logic to prevent double-scanning
- ✅ **Dashboard** - Real-time statistics and student lists
- ✅ **Background Service** - Continues tracking when app is minimized
- ✅ **Multi-School Support** - 10 pre-configured school flavors

### Advanced Features

- 📡 **MQTT Over TLS** - Secure real-time data publishing to AWS IoT
- 📍 **Distance-Based Tracking** - GPS updates every 2 meters
- 🔄 **Auto-Retry Mechanism** - Queued data syncs when connection restored
- 🔐 **X.509 Certificate Auth** - Secure AWS IoT communication
- 🌐 **GoRouter Navigation** - Intelligent routing with redirects
- 💾 **Hive Database** - Fast, lightweight local storage

---

## 🏗️ Architecture

This application follows **Clean Architecture** principles with clear separation of concerns:

```
┌─────────────────────────────────────────────────────┐
│              PRESENTATION LAYER                     │
│  ┌──────────────┐  ┌──────────────┐                │
│  │ UI (Screens) │  │   Widgets    │                │
│  └──────┬───────┘  └──────────────┘                │
│         │                                           │
│  ┌──────▼───────┐  ┌──────────────┐                │
│  │ BLoC/Cubit   │  │   Provider   │                │
│  └──────┬───────┘  └──────┬───────┘                │
└─────────┼──────────────────┼───────────────────────┘
          │                  │
┌─────────▼──────────────────▼───────────────────────┐
│              DOMAIN LAYER                           │
│  ┌──────────────┐  ┌──────────────┐                │
│  │   Models     │  │ Repositories │                │
│  └──────────────┘  └──────┬───────┘                │
└───────────────────────────┼───────────────────────┘
                            │
┌───────────────────────────▼───────────────────────┐
│              DATA LAYER                             │
│  ┌──────────────────────────────────────┐          │
│  │    Repository Implementations        │          │
│  └──────┬────────────────┬──────────────┘          │
│         │                │                         │
│  ┌──────▼──────┐  ┌──────▼──────┐                 │
│  │   Remote    │  │    Local    │                 │
│  │ (API/MQTT)  │  │   (Hive)    │                 │
│  └─────────────┘  └─────────────┘                 │
└─────────────────────────────────────────────────────┘
```

### Design Patterns

- **Clean Architecture** - Separation of presentation, domain, and data layers
- **BLoC Pattern** - Business logic for features (Login, Trip, Student)
- **Provider Pattern** - Cross-cutting concerns (NFC, Auth)
- **Repository Pattern** - Abstraction over data sources
- **Dependency Injection** - GetIt for service location
- **Functional Error Handling** - Either type for error management

---

## 🛠️ Technology Stack

### Framework & Language

- **Flutter** `3.24.5` - Cross-platform mobile framework
- **Dart** `3.5.4` - Programming language

### State Management

- `flutter_bloc` `^8.1.6` - BLoC/Cubit pattern for business logic
- `provider` `^6.0.5` - ChangeNotifier for app-wide state

### Navigation

- `go_router` `^14.2.7` - Declarative routing with redirects

### Local Database

- `hive_flutter` `^1.1.0` - Fast, lightweight NoSQL database
- `hive_generator` `^2.0.1` - Code generation for type adapters
- `build_runner` `^2.4.13` - Build system

### Network & Communication

- `dio` `^5.1.2` - HTTP client with interceptors
- `mqtt_client` `^10.5.1` - MQTT protocol for AWS IoT

### NFC

- `nfc_manager` `^4.1.1` - NFC tag reading and writing
- `nfc_manager_ndef` `^0.1.0` - NDEF message parsing

### Location Services

- `geolocator` `^13.0.1` - GPS positioning
- `location` `^5.0.3` - Location services
- `flutter_foreground_task` `^8.10.0` - Background location tracking

### Utilities

- `either_dart` `^1.0.0` - Functional error handling
- `freezed` `^2.5.7` - Immutable state classes
- `get_it` `^8.0.0` - Dependency injection
- `connectivity_plus` `^6.0.5` - Network connectivity monitoring
- `permission_handler` `^11.3.1` - Runtime permissions
- `wakelock_plus` `^1.2.8` - Prevent device sleep
- `device_info_plus` `^10.1.2` - Device information (IMEI)
- `fluttertoast` `^8.2.8` - Toast notifications
- `intl` `^0.19.0` - Date/time formatting

### Multi-Flavor Support

- `flutter_flavorizr` `^2.2.3` - White-label app configuration
- `flutter_launcher_icons` `^0.14.1` - App icon generation

---

## 📁 Project Structure

```
lib/
├── app/
│   └── my_app.dart                 # App initialization & root widget
├── core/
│   ├── error/
│   │   └── my_error.dart          # Error classes
│   ├── routes/
│   │   └── app_routes.dart        # GoRouter configuration
│   └── services/
│       ├── api_services.dart      # DioAPIServices class
│       └── dependancy_injection.dart # GetIt setup
├── data/
│   ├── repositories_impl/
│   │   └── repository_impl.dart   # Repository implementations
│   └── resource/
│       ├── local/
│       │   └── trip_db.dart       # Hive database operations
│       └── remote/
│           ├── api_service.dart   # API endpoints
│           ├── app_providers.dart # Provider setup
│           └── dependancy_injection.dart
├── domain/
│   ├── models/
│   │   ├── student.dart           # Student model (Hive)
│   │   ├── trip_model.dart        # Trip attendance model
│   │   ├── location_model.dart    # GPS location model
│   │   └── student_attendance_model.dart
│   └── repository/
│       └── repository.dart        # Repository interfaces
├── presentation/
│   ├── location/
│   │   └── sevices/
│   │       └── background_service.dart # Foreground service
│   ├── pages/
│   │   ├── home/
│   │   │   └── home_screen.dart   # Main dashboard
│   │   ├── login/
│   │   │   ├── cubit/
│   │   │   │   └── login_cubit.dart
│   │   │   ├── repository/
│   │   │   │   └── login_repository.dart
│   │   │   └── login_screen.dart
│   │   ├── Students/
│   │   │   ├── cubit/
│   │   │   │   └── student_cubit.dart
│   │   │   └── repository/
│   │   │       └── student_repository.dart
│   │   ├── trip/
│   │   │   ├── cubit/
│   │   │   │   └── trip_cubit.dart
│   │   │   ├── repository/
│   │   │   │   └── trip_repository.dart
│   │   │   └── transport_screen.dart
│   │   └── markAttendance/
│   │       └── mark_attendance_screen.dart
│   ├── providers/
│   │   ├── nfc_provider.dart      # NFC + MQTT + Location
│   │   └── auth_provider.dart     # Authentication state
│   └── widgets/
│       ├── all_student_component.dart
│       ├── stop_component.dart
│       ├── in_out_button.dart
│       └── custom_drop_down.dart
├── utils/
│   ├── constants/
│   │   ├── api_constant.dart      # API URLs
│   │   └── db_constants.dart      # Hive box names
│   └── extensions/
│       └── device_info_extension.dart
├── flavors.dart                    # Flavor configuration
└── main.dart                       # App entry point
```

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK `>=3.24.5 <4.0.0`
- Dart SDK `>=3.5.4 <4.0.0`
- Android Studio / Xcode (for mobile development)
- NFC-enabled Android device (API 21+) or iOS device (iOS 13+)
- AWS IoT certificates (for MQTT)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd transport
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Generate Hive adapters**
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```

4. **Add AWS IoT certificates**
   Place the following files in `assets/certs/`:
   - `AmazonRootCA3.pem`
   - `certificate.pem.crt`
   - `private.pem.key`

5. **Generate app icons (optional)**
   ```bash
   flutter pub run flutter_launcher_icons
   ```

6. **Run the app**
   ```bash
   # Default flavor (pace)
   flutter run

   # Specific flavor
   flutter run --flavor demo -t lib/main.dart
   ```

---

## ⚙️ Configuration

### Environment Setup

The app uses multiple flavors for different schools. Each flavor has its own:
- Application ID / Bundle ID
- App name
- App icon
- Launch screen

Configuration is managed in:
- `flavorizr.yaml` - Flavor definitions
- `flutter_launcher_icons.yaml` - Icon configuration

### API Base URL

Edit `lib/utils/constants/api_constant.dart`:
```dart
static const String _baseBaseUrl = "https://paceeducation.com/website/transport/";
```

### MQTT Configuration

Edit `lib/presentation/providers/nfc_provider.dart`:
```dart
mqttClient = MqttServerClient(
  'a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com', // AWS IoT endpoint
  "$busId0/student", // Client ID
)
```

### Hive Box Names

Defined in `lib/utils/constants/db_constants.dart`:
```dart
static const String tripDb = "tripDb";
static const String settingsBox = "settingsBox";
static const String students = "students";
static const String studTrip = "studTrip";
static const String locationName = "locationName";
static const String tempStudentData = "tempStudentData";
```

---

## 🎨 App Flavors

### Available Flavors

| Flavor Code | School Name | Package ID | Status |
|-------------|-------------|------------|--------|
| `pace` | PACE INTL Transport | com.pacesharjah.transport | ✅ Active |
| `demo` | DEMO Transport | com.demo.transport | ✅ Active |
| `iiss` | IISS Transport | com.iiss.transport | ✅ Active |
| `gaes` | GAES Transport | com.gaes.transport | ✅ Active |
| `cbsa` | CBSA Transport | com.cbsa.transport | ✅ Active |
| `dpsa` | DPSA Transport | com.dpsa.transport | ✅ Active |
| `pbss` | PBSS Transport | com.pbss.transport | ✅ Active |
| `pmbs` | PMBS Transport | com.pmbs.transport | ✅ Active |
| `pcbs` | PCBS Transport | com.pcbs.transport | ✅ Active |
| `sisd` | Springfield Transport | com.sisd.transport | ✅ Active |

### Running a Specific Flavor

```bash
# Android
flutter run --flavor pace -t lib/main.dart
flutter run --flavor demo -t lib/main.dart

# iOS
flutter run --flavor pace -t lib/main.dart
```

### Building Release APK

```bash
# Android
flutter build apk --flavor pace -t lib/main.dart --release

# iOS
flutter build ios --flavor pace -t lib/main.dart --release
```

---

## 📡 API Documentation

### Base URL Pattern

```
https://paceeducation.com/website/transport/{schoolCode}/index.php
```

### Endpoints

#### 1. Login
```http
POST /index.php?page=login
Content-Type: multipart/form-data

username={username}
password={password}
```

**Response:**
```json
{
  "status": "success",
  "message": "Login successful"
}
```

#### 2. Trip Initialization
```http
GET /index.php?page=tripInit&IMEI={device_imei}
```

**Response:**
```json
{
  "bus": [
    {"id": "1", "number": "BUS-001"},
    {"id": "2", "number": "BUS-002"}
  ],
  "trip": [
    {"id": "1", "name": "Morning"},
    {"id": "2", "name": "Afternoon"}
  ]
}
```

#### 3. Start Trip
```http
POST /index.php?page=startTrip
Content-Type: multipart/form-data

page=startTrip
ACTION=START
IMEI={device_imei}
BUS_NO={bus_number}
START_TIME={datetime}
TRIP_TYPE={trip_type_id}
```

**Response:**
```json
{
  "trip_id": "12345"
}
```

#### 4. Get Students
```http
GET /index.php?page=getStudents&TRIP_ID={trip_id}
```

**Response:**
```json
[
  {
    "studCode": "STD001",
    "studName": "John Doe",
    "grade": "Grade 5",
    "nfcTag": "1234567890"
  }
]
```

#### 5. Stop Trip
```http
POST /index.php?page=startTrip
Content-Type: multipart/form-data

page=startTrip
ACTION=STOP
IMEI={device_imei}
TRIP_ID={trip_id}
STOP_TIME={datetime}
```

---

## 💾 Database Schema

### Hive Boxes

#### 1. **settingsBox** (Map)
General application settings
```dart
{
  "schoolCode": "pace" // Selected school
}
```

#### 2. **tripDb** (Map)
Active trip metadata
```dart
{
  "busId": "BUS-001",
  "tripId": "12345",
  "tripName": "1", // Trip type ID
  "topic": "pace/transport/bus/BUS-001", // Location MQTT topic
  "topicTow": "pace/transport/student/BUS-001", // Attendance MQTT topic
  "logged": "true"
}
```

#### 3. **students** (Box<Student>)
Student master data
```dart
@HiveType(typeId: 0)
class Student {
  @HiveField(0) String? studCode;    // Admission number
  @HiveField(1) String? studName;    // Student name
  @HiveField(2) String? grade;       // Class/grade
  @HiveField(3) String? nfcTag;      // NFC card UID
  @HiveField(4) DateTime? lastAttendance;
}
```

#### 4. **studTrip** (Box<TripModel>)
Attendance records
```dart
@HiveType(typeId: 1)
class TripModel {
  @HiveField(0) int? id;
  @HiveField(1) String? tripId;
  @HiveField(2) String? nfcTag;
  @HiveField(3) String? studCode;
  @HiveField(4) String? name;
  @HiveField(5) String? entryTime;
  @HiveField(6) String? exitTime;
  @HiveField(7) String? entryStat;   // "1" = marked, "0" = not marked
  @HiveField(8) String? exitStat;    // "1" = marked, "0" = not marked
  @HiveField(9) String? entryLat;
  @HiveField(10) String? entryLong;
  @HiveField(11) String? exitLat;
  @HiveField(12) String? exitLong;
  @HiveField(13) DateTime? lastUpdated;
}
```

#### 5. **tempStudentData** (Box<StudentAttendanceModel>)
MQTT sync queue (cleared after successful publish)
```dart
@HiveType(typeId: 3)
class StudentAttendanceModel {
  // Same fields as TripModel
  // Used for queuing attendance data before MQTT publish
}
```

#### 6. **locationName** (Box<LocationModel>)
GPS location sync queue
```dart
@HiveType(typeId: 2)
class LocationModel {
  @HiveField(0) String? latitude;
  @HiveField(1) String? longitude;
  @HiveField(2) String? busNumber;
  @HiveField(3) String? tripId;
  @HiveField(4) String? time;
}
```

---

## 📡 MQTT Integration

### AWS IoT Configuration

```yaml
Broker: a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com
Port: 8883
Protocol: MQTT over TLS (Secure WebSocket)
Authentication: X.509 Client Certificates
Client ID: {busNumber}/student
```

### Certificate Files

Required in `assets/certs/`:
- `AmazonRootCA3.pem` - Amazon Root CA certificate
- `certificate.pem.crt` - Client certificate
- `private.pem.key` - Private key

### MQTT Topics

#### 1. Location Topic
```
Topic: {schoolCode}/transport/bus/{busNumber}
Payload: JSON array of LocationModel
Frequency: Every 2 meters movement
```

**Example:**
```json
[
  {
    "latitude": "25.3463",
    "longitude": "55.4209",
    "busNumber": "BUS-001",
    "tripId": "12345",
    "time": "2025-12-24 10:30:45"
  }
]
```

#### 2. Attendance Topic
```
Topic: {schoolCode}/transport/student/{busNumber}
Payload: JSON array of StudentAttendanceModel
Frequency: Every 5 seconds (if data exists)
```

**Example:**
```json
[
  {
    "tripId": "12345",
    "nfcTag": "1234567890",
    "studCode": "STD001",
    "name": "John Doe",
    "entryTime": "2025-12-24 08:15:30",
    "exitTime": null,
    "entryStat": "1",
    "exitStat": "0",
    "entryLat": "25.3463",
    "entryLong": "55.4209",
    "exitLat": null,
    "exitLong": null
  }
]
```

### Data Synchronization Flow

```
1. NFC Scan → Save to Hive (studTrip + tempStudentData)
2. Timer (every 5s) → Check connectivity
3. If connected → Publish to MQTT
4. If success → Clear tempStudentData queue
5. If failure → Keep in queue, retry on next cycle
```

---

## 📱 User Guide

### Login

1. Launch the app
2. Select your school from the dropdown
3. Enter username and password
4. Grant location permissions (required)
5. Tap **LOGIN**

### Starting a Trip

1. After login, you'll see the Transport Screen
2. Select **Bus Number** from dropdown
3. Select **Trip Type** (Morning/Afternoon/etc.)
4. Tap **START** button
5. Wait for students to load
6. Navigate to Home Screen

### Marking Attendance (NFC)

1. Ensure NFC is enabled on device
2. Toggle **IN/OUT** button based on entry or exit
3. Student taps their NFC card on the device
4. App reads NFC UID and matches to student
5. GPS location is captured automatically
6. Attendance is marked and saved locally
7. Data syncs to server via MQTT (every 5 seconds)
8. Toast notification confirms "Attendance marked"

### Viewing Dashboard

- **Total Students**: Count of students on this trip
- **Entry Count**: Students who entered the bus
- **Exit Count**: Students who exited the bus
- **Exception Count**: Students with incomplete data
- **All Students List**: Real-time list with attendance status

### Ending a Trip

1. Tap the **Stop** button (if implemented)
2. Or logout to end the trip

### Logout

1. Tap **Logout** button
2. All local trip data will be cleared
3. Navigate back to login screen

---

## 🔧 Development

### Code Generation

Generate Hive adapters and Freezed classes:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Watch for changes:
```bash
flutter pub run build_runner watch
```

### Debugging

Enable debug logging in `nfc_provider.dart`:
```dart
import 'dart:developer';

log("NFC Tag: $nfcData", name: "NFC_PROVIDER");
```

### Testing NFC

- Use physical device (NFC not available in emulator)
- Ensure NFC is enabled in device settings
- Use NDEF-formatted NFC tags
- Test with different tag types (NTAG213, MIFARE Classic, etc.)

### Hot Reload

```bash
# Press 'r' in terminal for hot reload
# Press 'R' for hot restart
```

### Clean Build

```bash
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter run
```

---

## 📋 Student Attendance & NFC

A dedicated technical reference explains **how student attendance is managed**, **how NFC is read**, and the full tap-to-mark flow:

→ **[ATTENDANCE_AND_NFC.md](ATTENDANCE_AND_NFC.md)**

It covers:

- How attendance is stored (`studTrip`, `tempStudentData`) and synced (MQTT)
- NFC read steps (UID extraction, `toDec`, student lookup) and code locations
- When a tap marks attendance (trip started, NFC listening, IN/OUT toggle)
- End-to-end flow from setup → tap → save → MQTT publish
- Data models, Hive boxes, and MQTT vs REST (studAtt API is unused)

---

## ⚠️ Known Issues

### Critical Bugs

1. **Exit Time Display Bug** - [mark_attendance_screen.dart:106](lib/presentation/pages/markAttendance/mark_attendance_screen.dart#L106)
   - Exit time shows `entryTime` instead of `exitTime`
   - **Fix:** Change to `tripModel.exitTime.toString()`

2. **Security: Private Keys in App Bundle**
   - AWS IoT certificates bundled in `assets/certs/`
   - Anyone can extract from APK/IPA
   - **Fix:** Use secure key storage or certificate vending

3. **Inverted Boolean Logic** - [background_service.dart:69-80](lib/presentation/location/sevices/background_service.dart#L69-L80)
   - `stopService()` returns `false` on success, `true` on failure
   - **Fix:** Correct the boolean assignment

4. **JSON Double Decode** - [api_services.dart:27-28](lib/core/services/api_services.dart#L27-L28)
   - Dio already parses JSON, calling `json.decode()` again crashes
   - **Fix:** Remove `json.decode()` wrapper

### High Priority Issues

5. **BuildContext Used After Async** - [nfc_provider.dart:1](lib/presentation/providers/nfc_provider.dart#L1)
   - Missing `if (!context.mounted) return;` checks
   - Can cause crashes when widget is disposed

6. **MQTT Not Disconnected** - [nfc_provider.dart:367-372](lib/presentation/providers/nfc_provider.dart#L367-L372)
   - Missing `mqttClient.disconnect()` in `dispose()`
   - Causes resource leaks and battery drain

7. **Data Loss Risk** - [nfc_provider.dart:110-111](lib/presentation/providers/nfc_provider.dart#L110-L111)
   - Clears local cache before verifying MQTT publish success
   - Data permanently lost if publish fails silently

### Medium Priority

8. **Battery Drain** - Aggressive timers (5-second intervals)
9. **Hardcoded Endpoints** - AWS IoT URL in source code
10. **Race Conditions** - Duplicate detection without locking

---

## 🤝 Contributing

### Development Workflow

1. Create a feature branch
   ```bash
   git checkout -b feature/your-feature-name
   ```

2. Make your changes
3. Run tests (if available)
4. Format code
   ```bash
   dart format .
   ```

5. Analyze code
   ```bash
   flutter analyze
   ```

6. Commit changes
   ```bash
   git commit -m "feat: your feature description"
   ```

7. Push and create PR
   ```bash
   git push origin feature/your-feature-name
   ```

### Coding Standards

- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Use `flutter_lints` for code analysis
- Add comments for complex business logic
- Write meaningful commit messages
- Keep functions small and focused
- Handle errors gracefully

### Git Commit Convention

```
feat: Add new feature
fix: Bug fix
docs: Documentation changes
style: Code formatting
refactor: Code restructuring
test: Add tests
chore: Maintenance tasks
```

---

## 📄 License

Copyright © 2025 PACE Education. All rights reserved.

---

## 📞 Support

For issues or questions:
- Create an issue in the repository
- Contact development team
- Email: support@paceeducation.com

---

## 📚 Additional Resources

- [Flutter Documentation](https://flutter.dev/docs)
- [Dart Documentation](https://dart.dev/guides)
- [Hive Documentation](https://docs.hivedb.dev/)
- [BLoC Pattern](https://bloclibrary.dev/)
- [AWS IoT Core](https://docs.aws.amazon.com/iot/)
- [NFC Manager Plugin](https://pub.dev/packages/nfc_manager)

---

## 🗺️ Roadmap

### Upcoming Features

- [ ] Manual attendance marking (fallback for NFC failures)
- [ ] Student search functionality
- [ ] Attendance reports and analytics
- [ ] Push notifications for parents
- [ ] QR code attendance (alternative to NFC)
- [ ] Multi-language support
- [ ] Dark mode theme
- [ ] Offline attendance history
- [ ] Export attendance data (CSV/Excel)
- [ ] Driver profile and management

### Performance Improvements

- [ ] Optimize MQTT publish frequency
- [ ] Reduce battery consumption
- [ ] Implement proper data pagination
- [ ] Add caching for student data
- [ ] Optimize location tracking intervals

### Security Enhancements

- [ ] Move certificates to secure storage
- [ ] Implement certificate rotation
- [ ] Add biometric authentication
- [ ] Encrypt local database
- [ ] Add session timeout

---

**Built with ❤️ using Flutter**
