# ProgList — Developer Task & GitHub Project Manager

Το **ProgList** είναι μια native εφαρμογή παραγωγικότητας για **macOS** και **iOS** (σε **SwiftUI** & **SwiftData**), σχεδιασμένη για προγραμματιστές. Συνδυάζει την οργάνωση τοπικών projects και εργασιών με τη διαχείριση αποθετηρίων GitHub, την εξαγωγή context για εργαλεία AI (LLM Bridge) και ένα συνοδευτικό **Progressive Web App (PWA)**.

> **Showcase / Portfolio Έκδοση:** Το παρόν branch (`showcase-demo`) αποτελεί καθαρή έκδοση παρουσίασης. Όλα τα API keys, OAuth credentials, database URLs και προσωπικά στοιχεία έχουν αφαιρεθεί ή αντικατασταθεί με ασφαλή placeholders/stubs.

---

## Βασικές Δυνατότητες

- **Native macOS & iOS εμπειρία:** Κατασκευασμένο με SwiftUI, SwiftData και προσαρμοστικό UI (Light / Dark / System mode) σύμφωνα με τα Apple Human Interface Guidelines.
- **Οργάνωση Projects & Tasks:** Φάκελοι τοπικών projects, προτεραιότητες, καταστάσεις εργασιών, αναζήτηση και keyboard shortcuts (`⌘N`, `⇧⌘N`, `⌘F`, `⌘R`).
- **GitHub Integration & Issues:** Σύνδεση με GitHub repositories, προβολή/συγχρονισμός issues και διαχείριση πολλαπλών λογαριασμών.
- **AI / LLM Bridge:** Εξαγωγή ενεργών εργασιών και context σε καθαρή μορφή Markdown για άμεση χρήση με AI assistants.
- **Multi-Device Sync & PWA:** Υποστήριξη τοπικού peer-to-peer συγχρονισμού, cloud sync stubs (Firebase / Google Drive) και web interface (`docs/`).

---

## Στιγμιότυπα (Screenshots)

### 1. Κύρια Προβολή Εργασιών & Projects (Light Mode)
![Κύρια Προβολή Εργασιών](screenshots/1.png)

### 2. Analytics, Insights & AI Σύνοψη (Dark Mode)
![Analytics & Insights](screenshots/2.png)

---

## Δομή Φακέλων

```text
ProgList/
├── ProgList/                  # Κύριος κώδικας SwiftUI & SwiftData (macOS & iOS)
│   ├── Models/                # Μοντέλα δεδομένων (ProgTask, ProjectRepo, ProjectFolder κ.ά.)
│   ├── Services/              # Υπηρεσίες (GitHub, Sync, Keychain, OAuth stubs, LLMBridge)
│   ├── Views/                 # Οθόνες & UI components
│   ├── Extensions/            # Theme & UI extensions
│   └── Assets.xcassets/       # App icons & χρωματικά θέματα
├── docs/                      # Στατικό Progressive Web App (HTML/CSS/JS)
├── ProgList_Logos/            # Εναλλακτικά λογότυπα & assets
├── screenshots/               # Στιγμιότυπα εφαρμογής για το portfolio
├── ProgList.xcodeproj/        # Xcode project configuration
└── Info.plist                 # Ρυθμίσεις εφαρμογής & URL schemes
```

---

## Μεθοδολογία Ανάπτυξης

Η εφαρμογή υλοποιήθηκε μέσω **AI-assisted development (vibe coding)**, με δική μου ευθύνη στον σχεδιασμό ροών, τον έλεγχο λειτουργικότητας και το debugging.

---

All Rights Reserved — Δημιουργήθηκε για εκπαιδευτικούς σκοπούς και παρουσίαση portfolio.
