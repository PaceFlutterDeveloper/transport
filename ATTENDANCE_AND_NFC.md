# 📋 Student Attendance & NFC — Technical Reference

A detailed reference for how the Transport app manages **student attendance** and **NFC card reading**, including data flow, code locations, and step-by-step behaviour.

---

## 📋 Table of Contents

- [Overview](#overview)
- [How Student Attendance Is Managed](#how-student-attendance-is-managed)
- [How Student NFC Is Read](#how-student-nfc-is-read)
- [Code Locations](#code-locations)
- [When Does a Tap Mark Attendance?](#when-does-a-tap-mark-attendance)
- [Complete Flow: How Attendance Is Marked](#complete-flow-how-attendance-is-marked)
- [Data Models & Storage](#data-models--storage)
- [Sync: MQTT vs REST API](#sync-mqtt-vs-rest-api)

---

## Overview

- **Attendance** = **entry** (boarding, IN) and **exit** (alighting, OUT) per trip.
- Students tap **NFC cards** on the device. The app reads the **UID**, finds the student, records **IN** or **OUT** based on a **Trip Mode** toggle, stores locally, and syncs via **MQTT**.
- **REST API** for attendance (`markStudent` / `studAtt`) exists but is **not used**; sync is **MQTT-only**.

---

## How Student Attendance Is Managed

### Data Flow

1. **Local storage (Hive)**
   - **`studTrip`** (Box&lt;TripModel&gt;): Per-tap attendance (entry/exit times, lat/long). Source of truth on device.
   - **`tempStudentData`** (Box&lt;StudentAttendanceModel&gt;): Queue of attendance records to be sent.

2. **Sync**
   - **MQTT**: Every **5 seconds**, `sendData()` publishes `tempStudentData` to  
     `{schoolCode}/transport/student/{busNo}`. On success, the queue is cleared.
   - **REST**: `StudentRepository.markStudent()` POSTs to `index.php?page=studAtt` but is **never called**.

3. **Entry vs exit**
   - Handled in **`TripDB.processTrip()`** (`lib/data/resource/local/trip_db.dart`):
     - **New tap + IN** → new trip row (entry only).
     - **Same card again + OUT** → update that row with exit time/location.
     - **New tap + OUT** (no prior entry) → treated as **entry** (exit-as-entry).
     - **Duplicate** (e.g. same IN twice) → rejected; toast: *"Duplicate Attendance marked"*.

### IN / OUT Toggle

- **Trip Mode** on **Home** has an **IN / OUT** switch (`InOutSwitch` in `lib/presentation/widgets/in_out_button.dart`).
- **IN** = next tap(s) count as **entry** (boarding).
- **OUT** = next tap(s) count as **exit** (alighting).
- Default is **IN**. The app does **not** infer entry/exit from the card; it uses only the toggle.

---

## How Student NFC Is Read

NFC is handled by **`NfcProvider`** using **`nfc_manager`** and **`nfc_manager_ndef`**.

### Where NFC Runs

| Screen / Event              | Behaviour                                                                 |
|----------------------------|---------------------------------------------------------------------------|
| **Home** `initState`       | `listenForNFCEvents(context)` — starts NFC, MQTT, location, 5s timer.    |
| **Transport** (after Start)| `listenForNFCEvents` + `fetchStudent(tripId)`, then navigate to Home.    |
| **Mark Attendance**        | `listenForNFCEvents` when app returns to **foreground** (`onAppForeground`). |

### NFC Read Steps (Code Flow)

| Step | What happens | Where |
|------|--------------|--------|
| 1 | Start NFC session | `NfcProvider.listenForNFCEvents()` → `NfcManager.instance.startSession(...)` |
| 2 | Tag discovered | `onDiscovered: (NfcTag tag) => _handleNfcTag(tag)` |
| 3 | NDEF check | `Ndef.from(tag)`; if `null` → toast *"This tag is not compatible with NDEF…"* and return |
| 4 | Read NDEF | `await ndef.read()` |
| 5 | Get UID | Read `tag.data` → `nfca` / `nfcb` / `nfcf` / `nfcv` → `identifier` (`Uint8List`) |
| 6 | UID → number | `toDec(identifier)` (bytes → int) → `nfcData` |
| 7 | Student lookup | `StudentDb.getStudentByNfcTag(nfcData.toString())` |
| 8 | Location | `Geolocator.getCurrentPosition()` |
| 9 | Build record | `_createTripModel(student, position)` — uses `isInOut` for IN vs OUT |
| 10 | Save & queue | `_processAttendance()` → `TripDB.processTrip()` + add to `tempStudentData` |

### UID Conversion

- **`toDec`** (`lib/presentation/providers/nfc_provider.dart`, ~lines 99–107): converts UID bytes to a single decimal integer (e.g. `[0x12, 0x34, 0x56]` → `5649426`).
- This value is used as the **NFC tag ID** and must match **`Student.nfcTag`** in the `students` Hive box.

### Polling Options

- `NfcPollingOption.iso14443`
- `NfcPollingOption.iso15693`

---

## Code Locations

| Purpose | File(s) |
|--------|---------|
| NFC session, tag handling, MQTT publish, location | `lib/presentation/providers/nfc_provider.dart` |
| Student lookup by NFC tag | `lib/data/resource/local/student_db.dart` |
| Trip/attendance processing (entry/exit, duplicates) | `lib/data/resource/local/trip_db.dart` |
| Trip + attendance models | `lib/domain/models/trip_model.dart`, `student_attendance_model.dart` |
| Student model | `lib/domain/models/students_model.dart` |
| IN/OUT toggle UI | `lib/presentation/widgets/in_out_button.dart`, `trip_component.dart` |
| Home (NFC start, Trip Mode) | `lib/presentation/pages/home/home_screen.dart` |
| Mark Attendance (NFC on resume) | `lib/presentation/pages/markAttendance/mark_attendance_screen.dart` |
| Trip start, student fetch | `lib/presentation/pages/trip/cubit/trip_cubit.dart`, `pages/transport_screen.dart` |
| Fetch students API | `lib/presentation/pages/Students/repository/student_repository.dart` |
| MQTT / trip config | Hive `tripDb` box: `topic`, `topicTow`, `busId`, `tripId` |

---

## When Does a Tap Mark Attendance?

A tap marks attendance **only if**:

1. **A trip has been started**  
   User selected Bus and Trip on **Transport** and tapped **START**. `tripId`, `busId`, and MQTT topics are stored in `tripDb`.

2. **NFC listening is active**  
   `listenForNFCEvents` has been run (e.g. on **Home** after start, or when **Mark Attendance** returns to foreground).

3. **IN or OUT is set**  
   User has chosen **IN** or **OUT** via the **Trip Mode** toggle on Home (default is IN).

4. **Device supports NFC**  
   NFC is enabled and the tag is held close enough to be read.

5. **Tag is NDEF-compatible**  
   Otherwise the app shows *"This tag is not compatible with NDEF…"* and does not mark.

**Short answer:** When the app is open, NFC is listening, a trip is started, and IN/OUT is set, a student tap **does** mark attendance (as IN or OUT per the toggle).

---

## Complete Flow: How Attendance Is Marked

### 1. Pre-setup (before any tap)

1. User **logs in**.
2. **Transport** → select **Bus** and **Trip** → tap **START**.
3. Backend creates a trip; app stores **tripId**, **busId**, **topic**, **topicTow** in Hive `tripDb`.
4. App fetches **students** for that trip (`getStudents` API) into Hive `students` (each has **studCode**, **studName**, **nfcTag**, etc.).
5. User is navigated to **Home**.
6. Home runs **`listenForNFCEvents`**: MQTT connect, location stream, 5s sync timer, NFC session.
7. User sets **Trip Mode** to **IN** or **OUT**.

### 2. Student taps NFC card

**User action:** Student holds NFC card near the phone.

**App flow:**

```
Tap → NFC detected → Read UID → Find student → Get GPS → Build record → Save locally → Queue for MQTT
```

### 3. Step-by-step (what the app does)

1. **Tag detected**  
   `NfcManager` fires `onDiscovered` → `_handleNfcTag(tag)`.

2. **Read tag**  
   - Ensure **NDEF** (`Ndef.from(tag)`). If not → toast and **stop**.  
   - Read NDEF message.  
   - From `tag.data` (nfca/nfcb/nfcf/nfcv) get **identifier** (UID bytes).

3. **UID → number**  
   `toDec(identifier)` → decimal → `nfcData` (used as NFC tag ID).

4. **Find student**  
   `StudentDb.getStudentByNfcTag(nfcData.toString())`.  
   - If found: use `studCode`, `studName`.  
   - If not: still create a record with empty `studCode` / `studName`.

5. **Location**  
   `Geolocator.getCurrentPosition()` → current lat/long for entry/exit.

6. **Build record**  
   **Trip Mode**:
   - **IN** → tap = **entry** (boarding).  
   - **OUT** → tap = **exit** (alighting).

   **TripModel** fields (simplified):

   | Field | IN tap | OUT tap |
   |-------|--------|--------|
   | **entryTime** | current time | `""` |
   | **exitTime** | `""` | current time |
   | **entryStat** | `"1"` | `"0"` |
   | **exitStat** | `"0"` | `"1"` |
   | **entryLat/Long** | current position | `0` |
   | **exitLat/Long** | `0` | current position |
   | **nfcTag** | UID string | UID string |
   | **studCode / name** | from lookup (or empty) | same |

   Plus **tripId** from `tripDb`, etc.

7. **Process and store**  
   **`TripDB.processTrip(tripModel)`**:
   - **New + IN** → new trip row (entry only).  
   - **New + OUT** → new row, treated as entry (exit-as-entry).  
   - **Existing + OUT** → update row with exit time/location.  
   - **Duplicate** → reject, toast *"Duplicate Attendance marked"*.

   If not duplicate:
   - Persist to **`studTrip`** (Hive).  
   - Build **StudentAttendanceModel**, add to **`tempStudentData`**.  
   - Toast: *"Attendance marked"* or *"Exit marked"*.

8. **Sync (MQTT)**  
   Every **5 seconds**, `sendData()`:
   - If online and MQTT connected → publish **`tempStudentData`** as JSON to  
     `{schoolCode}/transport/student/{busNo}`.  
   - On success → clear **`tempStudentData`**.

### 4. End-to-end diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  PRE SETUP                                                                  │
│  Login → Transport → Select Bus & Trip → START → Fetch students → Home      │
│  NFC session starts. User sets IN or OUT on Trip Mode.                      │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  STUDENT TAPS NFC CARD                                                      │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
         ┌────────────────────────────┼────────────────────────────┐
         ▼                            ▼                            ▼
   Read tag UID              Lookup student by           Get GPS location
   (bytes → decimal)         nfcTag in Hive              (lat, long)
         │                            │                            │
         └────────────────────────────┼────────────────────────────┘
                                      ▼
                        ┌─────────────────────────┐
                        │  Trip Mode = IN or OUT? │
                        └─────────────────────────┘
                               │           │
                    IN ────────┘           └──────── OUT
                     │                              │
                     ▼                              ▼
              Entry: time, lat/long           Exit: time, lat/long
              exit empty                     (or new entry if first tap)
                     │                              │
                     └──────────────┬───────────────┘
                                    ▼
                     ┌──────────────────────────────┐
                     │  TripDB.processTrip()        │
                     │  • New entry → add to studTrip│
                     │  • Exit after IN → update    │
                     │  • Duplicate → reject        │
                     └──────────────────────────────┘
                                    │
                                    ▼
                     ┌──────────────────────────────┐
                     │  Add to tempStudentData      │
                     │  Toast: "Attendance marked"  │
                     │  or "Exit marked"            │
                     └──────────────────────────────┘
                                    │
                                    ▼
                     ┌──────────────────────────────┐
                     │  Every 5 sec: sendData()     │
                     │  Publish tempStudentData     │
                     │  to MQTT → clear queue       │
                     └──────────────────────────────┘
```

---

## Data Models & Storage

### Hive boxes

| Box | Model | Purpose |
|-----|--------|---------|
| **`tripDb`** | Map (key/value) | Trip config: `busId`, `tripId`, `tripName`, `topic`, `topicTow`, `logged` |
| **`students`** | `Student` | Student master data (`studCode`, `studName`, `grade`, `nfcTag`, `lastAttendance`) |
| **`studTrip`** | `TripModel` | Attendance records (entry/exit per tap) |
| **`tempStudentData`** | `StudentAttendanceModel` | Queue for MQTT; cleared after successful publish |

### Key model fields

- **TripModel / StudentAttendanceModel**: `tripId`, `id`, `nfcTag`, `studCode`, `name`, `entryTime`, `exitTime`, `entryStat`, `exitStat`, `entryLat`, `entryLong`, `exitLat`, `exitLong`, `lastUpdated`.
- **Student**: `studCode`, `studName`, `grade`, `nfcTag`, `lastAttendance`.

---

## Sync: MQTT vs REST API

| | MQTT | REST (`markStudent` / `studAtt`) |
|--|------|-----------------------------------|
| **Used?** | ✅ Yes | ❌ No (never called) |
| **When** | Every 5s via `sendData()` | — |
| **Payload** | All records in `tempStudentData` as JSON | Single `TripModel` as `Json` in FormData |
| **Endpoint / topic** | `{schoolCode}/transport/student/{busNo}` | `index.php?page=studAtt` |
| **After success** | Clear `tempStudentData` | — |

Attendance is **stored locally** in **`studTrip`** and **`tempStudentData`**, and **synced only via MQTT**.

---

## Summary

- **How it’s marked:** Student taps NFC → app reads UID → finds student by `nfcTag` → uses IN/OUT toggle → updates **`studTrip`** and enqueues **`tempStudentData`** → toasts *"Attendance marked"* or *"Exit marked"*.
- **Where it’s stored:** **`studTrip`** (source of truth), **`tempStudentData`** (MQTT queue).
- **How it syncs:** MQTT every 5 seconds to `{schoolCode}/transport/student/{busNo}`. REST **studAtt** is unused.
- **IN vs OUT:** Decided only by the **Trip Mode** toggle (IN/OUT) on Home at tap time.

For more on the app (setup, APIs, DB schema, etc.), see the main [README.md](README.md).
