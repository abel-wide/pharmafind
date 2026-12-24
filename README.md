# PharmaFind 🏥💊

**Design and Development of an Android-Based Pharmacy Marketing, Locator, and Medicine Availability Application Using Flutter**

---

## 📌 Project Overview
**PharmaFind** is a mobile health discovery and pharmacy marketing platform developed in Flutter and Dart for Android. It bridges medicine seekers with participating pharmacies by enabling real-time search of medicine availability, location-based pharmacy discovery, contact confirmation, and directions, while providing participating pharmacies with a digital marketing platform to display verified stock, services, and operating hours.

> [!IMPORTANT]
> **Regulatory & Platform Boundary Notice:**  
> PharmaFind is a pharmacy locator and discovery marketing platform. It does **not** diagnose diseases, prescribe medications, guarantee physical stock, sell medicines directly, or replace professional medical advice.

---

## 🏗️ Architecture & Requirements Alignment

The codebase strictly implements the requirements specified in **Chapter One (Project Proposal)** and **Chapter Three (System Analysis & Design)**:

### 1. Stakeholders and Actor Permissions (Section 3.4)
- **Visitor / Medicine Seeker (`UserRole.visitor`)**: Public search by generic or brand name, browsing pharmacy profiles, viewing update timestamps, directions, without requiring an account (**FR-01**).
- **Registered Customer (`UserRole.customer`)**: All visitor functions plus saving bookmarks (**FR-17**, **UC-09**) and reporting inaccurate information (**FR-18**, **UC-10**).
- **Pharmacy Representative (`UserRole.pharmacyRep`)**: Submitting pharmacy registrations (**FR-04**, **UC-05**), managing only their own linked pharmacy profile (**FR-07**), and updating availability status (**FR-10**, **FR-11**, **UC-08**).
- **System Administrator (`UserRole.admin`)**: Reviewing pharmacy applications (**FR-05**, **UC-06**), moderating customer reports (**FR-19**, **UC-11**), and reviewing system activity logs (**FR-21**).
- **Content Reviewer (`UserRole.contentReviewer`)**: Reviewing and approving non-prescriptive educational descriptions before publication (**FR-20**, **UC-12**).

---

## 📋 Traceability to Functional Requirements

| Req ID | Requirement Description | Implementation in PharmaFind |
| :--- | :--- | :--- |
| **FR-01** | Visitor search without creating an account | Public access enabled by default in `HomeScreen` and `MedicineSearchScreen`. |
| **FR-02** | Registration & sign-in for protected actions | `AuthService` handles authentication, login, and customer registration. |
| **FR-03** | Enforce permissions according to approved roles | Role-based permission checks in `AuthService` and `DatabaseService`. |
| **FR-04** | Representative submits pharmacy registration | `PharmacyRegistrationScreen` records license, address, hours, and services. |
| **FR-05** | Administrator approves, rejects, or suspends registration | `AdminDashboardScreen` provides approval dialog with required audit notes. |
| **FR-06** | Only approved and active pharmacies appear publicly | `DatabaseService.getActivePharmacies()` strictly filters out pending/suspended pharmacies. |
| **FR-07** | Representatives update only their own pharmacy information | Enforced in `DatabaseService.updateListingAvailability()`. |
| **FR-08** | Submit new products for catalogue review | `DatabaseService.submitMedicineToCatalogue()`. |
| **FR-09** | Create listings using approved catalogue products | `ManageListingsScreen` allows selecting from verified `MedicineProduct` entities. |
| **FR-10** | Representatives update reported availability | 4 statuses: `Available`, `Limited availability`, `Unavailable`, `Not recently confirmed`. |
| **FR-11** | Record system timestamp and responsible user on update | Every update writes `lastUpdated` and `updatedByUserId`. |
| **FR-12** | Search by generic or brand name | Multi-field search in `MedicineSearchScreen`. |
| **FR-13** | Filter by product details and location | Filter chips for Dosage Form, Categories, and Area selection. |
| **FR-14** | Display pharmacy identity, availability, and update time | Handled via `AvailabilityBadge` and `FreshnessIndicator`. |
| **FR-15** | View contact details and directions options | Telephone dialer simulation and turn-by-turn guidance in `PharmacyDetailScreen`. |
| **FR-16** | Manual area selection when GPS is disabled | `LocationService` provides area dropdowns without forced GPS permissions. |
| **FR-17** | Save products or pharmacies | `SavedItemsScreen` with persistent customer bookmarks. |
| **FR-18** | Report inaccurate or inappropriate information | `ReportInaccurateScreen` allows customers to flag incorrect listings. |
| **FR-19** | Administrator review and resolve reports | `AdminDashboardScreen` report moderation queue. |
| **FR-20** | Educational descriptions published only after review | `ContentReviewScreen` approval workflow; unverified descriptions stay hidden. |
| **FR-21** | System activity audit log | `ActivityLog` tracks administrative reviews, registrations, and stock updates. |

---

## 🧪 Testing & Acceptance Criteria Verification (Section 3.13)

A complete automated test suite is provided in `test/business_rules_test.dart` validating:
1. **Visitor search without sign-in** -> Verified (Public search remains functional).
2. **Representative editing another pharmacy** -> Verified (Backend authorization rejects the request).
3. **Unapproved or suspended pharmacy listing** -> Verified (Excluded from public search results).
4. **Unknown manufacturing country** -> Verified (Displays `"Not confirmed"`).
5. **Freshness warning threshold** -> Verified (Listings older than 48 hours show freshness warnings).
6. **Location permission denied** -> Verified (Manual area selection works seamlessly).
7. **Educational content gating** -> Verified (Unreviewed descriptions are not published).

To run the automated tests:
```bash
flutter test
```

---

## 🚀 How to Run the Application

### 1. Prerequisites
- Flutter SDK (version 3.0.0 or higher)
- Android Studio / Android SDK command-line tools or Chrome (for web demonstration)

### 2. Set Active Workspace
Set your workspace to:
`C:\Users\abel\.gemini\antigravity\scratch\pharmafind`

### 3. Install Dependencies
```bash
flutter pub get
```

### 4. Launch the App
- On Android Device / Emulator:
  ```bash
  flutter run
  ```
- Or on Chrome for demonstration:
  ```bash
  flutter run -d chrome
  ```

---

## 👥 Demo Role Accounts & Rapid Switcher

PharmaFind includes a persistent **Role Switcher Bar** at the top of the application to test and demonstrate all 12 Use Cases instantly:

| Role | Demo User | Description |
| :--- | :--- | :--- |
| **Visitor** | `Guest Visitor` | Test unauthenticated medicine search and pharmacy discovery. |
| **Registered Customer** | `John Doe` | Test saving items and submitting inaccuracy reports. |
| **Pharmacy Representative** | `Dr. Sarah Jenkins` | Test managing stock for Kenema Pharmacy No. 1. |
| **System Administrator** | `Alex` | Test approving pending pharmacies and moderating reports. |
| **Content Reviewer** | `Pharm. Marcus Chen` | Test reviewing educational descriptions before publication. |

---

## 🌍 Local Ethiopian Study Area & Seed Data

- **Geographical Scope**: Addis Ababa, Ethiopia
  - **Arada Sub-City**: Kenema Pharmacy No. 1 (Churchill Avenue)
  - **Kirkos / Medical District**: Red Cross Specialized Pharmacy (Near Tikur Anbessa Hospital)
  - **Bole Sub-City**: Lion Care Pharmacy (Medhanialem Mall)
  - **Kolfe Keranio Sub-City**: Bethel Community Health & Drugstore
  - **Yeka Sub-City**: Megenagna Commercial Hub Pharmacy
- **Currency**: Ethiopian Birr (ETB)
- **Emergency / Confirmation**: Direct telephone contacts formatted with Ethiopian calling codes (`+251 11 ...`).

---

## 📱 Building the Android APK (Release Package)

To build a standalone installable APK file for Android smartphones:
```bash
flutter build apk --release
```
The compiled output is saved at:
`build/app/outputs/flutter-apk/app-release.apk`
