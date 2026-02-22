# Supplier Panel

A Flutter application for suppliers to manage their operations.

## Project Structure

This project follows a **feature-based architecture** with clear separation of concerns:

```
lib/supplier_panel/
├── core/                    # Shared core functionality
│   ├── constants/          # App-wide constants
│   ├── models/             # Base models and interfaces
│   ├── routing/            # Navigation configuration
│   ├── services/           # Base services
│   └── utils/              # Utility functions
│
├── features/               # Feature modules
│   ├── auth/              # Authentication feature
│   │   ├── data/
│   │   │   ├── models/
│   │   │   └── repositories/
│   │   ├── presentation/
│   │   │   └── pages/
│   │   └── providers/
│   │
│   ├── dashboard/         # Dashboard feature
│   │   └── presentation/
│   │       ├── pages/
│   │       └── widgets/
│   │
│   ├── orders/           # Orders management feature
│   │   ├── data/
│   │   │   ├── models/
│   │   │   └── repositories/
│   │   └── presentation/
│   │       └── pages/
│   │
│   ├── stock/            # Stock management feature
│   │   ├── data/
│   │   │   ├── models/
│   │   │   └── repositories/
│   │   └── presentation/
│   │       └── pages/
│   │
│   └── settings/         # Settings feature
│       └── presentation/
│           └── pages/
│
└── main.dart             # Application entry point
```

## Technology Stack

- **Flutter**: UI framework
- **Riverpod**: State management
- **go_router**: Navigation
- **Null Safety**: Enabled by default

## Setup Instructions

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Generate Riverpod code (when ready):**
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```

3. **Run the app:**
   ```bash
   flutter run
   ```

## Architecture Principles

- **Feature-based**: Each feature is self-contained with its own data, presentation, and providers
- **Separation of Concerns**: Clear boundaries between data, business logic, and presentation
- **Dependency Injection**: Using Riverpod for dependency management
- **Type Safety**: Full null safety enabled

## Next Steps

1. Implement authentication logic in `features/auth/`
2. Set up Firebase integration in `core/services/`
3. Implement business logic for each feature
4. Add unit and widget tests
5. Configure CI/CD pipeline

