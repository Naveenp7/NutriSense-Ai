<div align="center">

# 🥗 NutriSense AI

### Intelligent Nutritional Tracking, Meal Logging & Health Analytics Platform

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2.svg?logo=dart&logoColor=white)](https://dart.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Firestore_%26_Auth-FFCA28.svg?logo=firebase&logoColor=black)](https://firebase.google.com/)
[![Gemini AI](https://img.shields.io/badge/Gemini_AI-Flash_Vision_1.5-8E44AD.svg?logo=google&logoColor=white)](https://deepmind.google/technologies/gemini/)
[![Android](https://img.shields.io/badge/Android-Ready-3DDC84.svg?logo=android&logoColor=white)](https://android.com/)
[![iOS](https://img.shields.io/badge/iOS-Ready-000000.svg?logo=apple&logoColor=white)](https://apple.com/)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

*An AI-driven mobile wellness companion built with Flutter and Firebase. Uses Gemini Multimodal AI to instantly analyze meal photos, estimate macronutrients, sync medical records, and generate personalized health insights.*

---

</div>

## 📖 Detailed Project Overview

**NutriSense AI** transforms daily health management by turning multi-modal data (meal snapshots, medical records, hydration, and activity) into actionable biometric intelligence[cite: 7]. Built on **Flutter** and powered by **Google Gemini AI**, the application eliminates manual nutrition logging[cite: 7].

Users photograph their meals or medical reports[cite: 7]. NutriSense AI extracts granular nutritional compositions (Calories, Protein, Carbs, Fats, Micronutrients), flags potential allergen or dietary constraint conflicts, and syncs data to a cloud-backed Firestore database in real-time[cite: 7].

---

## ✨ Features Section

* **📸 Multimodal AI Meal Scanning**: Photo-to-macro decomposition using Gemini Vision models (`ai_service.dart`, `ai_prompt.dart`)[cite: 7].
* **📊 Comprehensive Health Analytics**: Interactive daily and weekly macro-tracking, hydration logs, and activity monitoring (`insights_screen.dart`, `analysis_screen.dart`)[cite: 7].
* **🏥 Medical Record & Allergen Sync**: Upload and parse clinical PDF/image records to automatically adjust nutritional recommendations (`medical_records_screen.dart`)[cite: 7].
* **🔔 Smart Reminders & Notifications**: Scheduled local notifications for meal tracking, water intake, and supplement schedules (`notification_service.dart`)[cite: 7].
* **🎨 Glassmorphism & Modern UI**: Sleek, responsive theme featuring custom goal rings, shimmer loading states, and dark/light adaptive mode support (`app_theme.dart`, `glass_card.dart`)[cite: 7].
* **📤 Premium Weekly Digest & Export**: Generate and share structured weekly progress cards with health coaches or friends (`weekly_report_service.dart`, `premium_share_card.dart`)[cite: 7].

---

## 🏗️ GitHub-Compatible Mermaid Architecture Diagram

```mermaid
graph TD
    subgraph MobileClient [Flutter Mobile Client Application]
        UI[Screen Views - lib/features/]
        Providers[State Providers - ChangeNotifier / Riverpod]
        Nav[App Router & Middleware - lib/core/navigation/]
    end

    subgraph CoreServices [Service & Utility Layer]
        AIService[AI Service - lib/services/ai_service.dart]
        DBService[Firestore Service - lib/services/firestore_service.dart]
        NotifService[Notification Service - lib/services/notification_service.dart]
    end

    subgraph DataModels [Domain Models]
        MealModel[MealEntry Model]
        MedicalModel[MedicalRecord Model]
        ProfileModel[UserProfile Model]
        ActivityModel[ActivityEntry Model]
    end

    subgraph CloudInfrastructure [Firebase & External Cloud Services]
        Auth[(Firebase Authentication)]
        Firestore[(Cloud Firestore Database)]
        Gemini[Google Gemini 1.5 Flash Vision AI API]
    end

    UI <--> Providers
    Providers <--> Nav
    Providers <--> CoreServices

    CoreServices --> DataModels
    AIService <-->|Multimodal Vision Requests| Gemini
    DBService <-->|Sync Collections & User State| Firestore
    UI <-->|User Auth State| Auth
    NotifService -->|Local System Alerts| MobileClient

```

---

## 🔄 Multimodal AI Meal Processing Pipeline

```mermaid
flowchart LR
    A[Camera Capture / Photo Selection] --> B[Image Compression & Encoding]
    B --> C[Construct Multimodal Prompt - ai_prompt.dart]
    C --> D[POST Request to Gemini Vision API]
    D --> E[Receive Raw JSON Response]
    E --> F[AI Insight Parser - insight_parser.dart]
    
    subgraph Data Extraction & Validation
        F --> F1[Macro Breakdown: Cal, Pro, Carb, Fat]
        F --> F2[Micronutrients & Health Rating]
        F --> F3[Allergen / Diet Conflict Flags]
    end
    
    F1 --> G[Instantiate MealEntry Model]
    F2 --> G
    F3 --> G
    G --> H[(Save to Firestore & Update Local State)]

```

---

## 📸 Medical Record & Insight Sync Flow

```mermaid
sequenceDiagram
    autonumber
    actor User as App User
    participant App as Flutter Mobile App
    participant AI as Gemini AI Engine
    participant DB as Cloud Firestore

    User->>App: Upload Lab Report / Medical Document
    App->>AI: Send Document Image + Medical Extraction Prompt
    AI-->>App: Return Extracted Metrics (e.g., HbA1c, Cholesterol, Allergens)
    App->>DB: Save MedicalRecord Entry
    DB-->>App: Confirm State Update
    App->>App: Re-calculate Target Macro & Diet Restriction Rules
    App-->>User: Display Updated Profile & Meal Warning Guards

```

---

## 📊 Feature Matrix

| Feature | Mobile App (iOS/Android) | AI Auto-Processing | Offline Sync Support |
| --- | --- | --- | --- |
| **Photo-Based Macro Estimation** | ✅ | ✅ | ❌ |
| **Manual Food Logging & Search** | ✅ | ❌ | ✅ |
| **Hydration Tracking** | ✅ | ❌ | ✅ |
| **Medical Record Parsing** | ✅ | ✅ | ❌ |
| **Weekly AI Health Digest** | ✅ | ✅ | ✅ |
| **Local Water & Meal Reminders** | ✅ | ❌ | ✅ |

---

## ⚡ Tech Stack

* **Framework**: [Flutter 3.x](https://flutter.dev/) (Dart 3.x)


* **State Management & Navigation**: Provider / Riverpod Pattern, `go_router` / Native Navigator


* **Artificial Intelligence**: Google Gemini AI (`google_generative_ai`)


* **Backend Cloud Services**: Firebase Authentication, Cloud Firestore


* **Local Notifications**: `flutter_local_notifications`

* **Theme & UI Controls**: Custom Glassmorphism, Google Fonts, Shimmer effects



---

## 📂 Complete Project Structure

```text
NutriSense-AI/
├── android/                         # Android native config & Gradle files[cite: 7]
│   └── app/
│       └── google-services.json     # Firebase Android config[cite: 7]
├── ios/                             # iOS native config & Xcode workspace[cite: 7]
├── assets/                          # Static images & icons[cite: 7]
├── lib/
│   ├── core/                        # Core application framework[cite: 7]
│   │   ├── navigation/
│   │   │   └── app_router.dart      # Central application router[cite: 7]
│   │   ├── utils/
│   │   │   ├── ai_parser_utils.dart # JSON cleaning & string helpers[cite: 7]
│   │   │   └── firebase_diagnostic_utils.dart # Firebase connection diagnostics[cite: 7]
│   │   ├── ai_prompt.dart           # Structured prompt templates for Gemini AI[cite: 7]
│   │   └── app_theme.dart           # Color palettes, typography, & themes[cite: 7]
│   ├── features/                    # Feature modules (Clean Architecture)[cite: 7]
│   │   ├── activity/                # Physical activity tracking screen[cite: 7]
│   │   ├── analysis/                # Nutritional trends & chart views[cite: 7]
│   │   ├── auth/                    # Login & registration flows[cite: 7]
│   │   ├── food/                    # Meal logging, scanning, & detail views[cite: 7]
│   │   ├── home/                    # Central daily dashboard view[cite: 7]
│   │   ├── insights/                # Weekly digests & share card generator[cite: 7]
│   │   ├── medical/                 # Clinical records & allergen config[cite: 7]
│   │   ├── onboarding/              # Multi-step health goal wizard[cite: 7]
│   │   ├── profile/                 # User preferences & settings[cite: 7]
│   │   └── reminders/               # Local reminder manager[cite: 7]
│   ├── models/                      # Immutable Dart data models[cite: 7]
│   │   ├── activity_entry.dart      # Activity data structure[cite: 7]
│   │   ├── hydration_entry.dart     # Water tracking model[cite: 7]
│   │   ├── meal_entry.dart          # Meal & macro data model[cite: 7]
│   │   ├── medical_record.dart      # Lab report model[cite: 7]
│   │   ├── reminder_entry.dart       # Alert timing model[cite: 7]
│   │   └── user_profile.dart        # User profile & dietary target model[cite: 7]
│   ├── services/                    # Business logic & API wrappers[cite: 7]
│   │   ├── ai_service.dart          # Gemini API client & vision handlers[cite: 7]
│   │   ├── firestore_service.dart   # Cloud Firestore CRUD operations[cite: 7]
│   │   ├── notification_service.dart# Local notification scheduler[cite: 7]
│   │   └── weekly_report_service.dart # Weekly summary generator[cite: 7]
│   ├── utils/
│   │   └── insight_parser.dart      # Health score & advice extractor[cite: 7]
│   ├── widgets/                     # Reusable design components[cite: 7]
│   │   ├── ai_insight_beauty_card.dart # Visual AI advice card[cite: 7]
│   │   ├── glass_card.dart          # Glassmorphism container[cite: 7]
│   │   ├── goal_ring.dart           # Radial progress indicator[cite: 7]
│   │   └── shimmer_loading.dart     # Animated skeletal loader[cite: 7]
│   └── main.dart                    # Application bootstrap & entry point[cite: 7]
├── analysis_options.yaml            # Linter rules[cite: 7]
└── pubspec.yaml                     # Dependencies & package manifest[cite: 7]

```

---

## 🚀 Installation & Local Setup

### Prerequisites

* [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.19+ recommended)
* [Dart SDK](https://dart.dev/get-dart)
* Android Studio or Xcode for emulator/device testing
* A Google Gemini API Key from [Google AI Studio](https://aistudio.google.com/)

### Quick Start

1. **Clone the repository**:
```bash
git clone [https://github.com/your-username/NutriSense-AI.git](https://github.com/your-username/NutriSense-AI.git)
cd NutriSense-AI

```


2. **Install Flutter dependencies**:
```bash
flutter pub get

```


3. **Configure Firebase**:
Place your `google-services.json` inside `android/app/` (for Android) or `GoogleService-Info.plist` inside `ios/Runner/` (for iOS).


4. **Set Up Environment Variables**:
Create a `.env` file or supply your Gemini API key inside your app configuration:
```env
GEMINI_API_KEY=your_google_gemini_api_key_here

```


5. **Run the Application**:
```bash
flutter run

```



---

## ⚙️ Configuration

| Parameter | Default Value | Description |
| :--- | :--- | :--- |
| `GEMINI_API_KEY` | `""` | Google Gemini API key used for multimodal meal analysis |
| `DEFAULT_DAILY_CALORIES` | `2000` | Baseline daily caloric target before custom onboarding |
| `DEFAULT_HYDRATION_GOAL` | `2500` | Target daily fluid intake (ml) |
| `ENABLE_DIAGNOSTICS` | `true` | Enables Firebase and AI service connection logs |

---

## 🔌 API & Service Reference

### 1. Gemini AI Meal Analysis (`AIService.analyzeMealImage`)

* **Input**: `File imageFile`, `String userPrompt`

* **Output**: `Future<Map<String, dynamic>>` containing structured macros and advice.


* **Example Parsed Result**:
```json
{
  "foodName": "Grilled Chicken Salad with Avocado",
  "calories": 450,
  "proteinGrams": 38.5,
  "carbGrams": 12.0,
  "fatGrams": 22.0,
  "healthScore": 9.2,
  "allergens": ["Tree Nuts"],
  "insights": "Excellent lean protein source with healthy monounsaturated fats."
}

```



### 2. Firestore Sync (`FirestoreService.saveMealEntry`)

* **Method**: Saves a `MealEntry` document to the authenticated user's `meals` sub-collection in Cloud Firestore.



---

## 🛣️ Future Improvements

* [ ] **Barcode Scanner Integration**: Quick-scan packaged food items via Open Food Facts API.
* [ ] **Wearable Health Sync**: Native Apple HealthKit and Google Health Connect integrations.
* [ ] **Dietitian Portal**: Exportable PDF/CSV reports for medical practitioners and clinical nutritionists.

