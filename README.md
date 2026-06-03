# Kakulator

Kakulator adalah aplikasi kalkulator sederhana dengan Flutter sebagai UI dan Python
sebagai mesin perhitungan melalui API lokal.

## Menjalankan

Jalankan web dan API Python:

```powershell
python python/server.py
```

Buka:

```text
http://localhost:3000
```

Jalankan Flutter web jika ingin memakai UI Flutter:

```powershell
flutter run -d web-server --web-port 3001
```

Buka:

```text
http://localhost:3001
```

Jika API Python memakai port lain, jalankan Flutter dengan:

```powershell
flutter run -d web-server --web-port 3001 --dart-define=CALCULATOR_API_URL=http://localhost:8001
```

## Test

```powershell
python -m unittest discover -s python/tests
flutter test
```

## Struktur

- `lib/main.dart`: UI Flutter.
- `python/calculator_engine.py`: parser dan evaluator kalkulator.
- `python/server.py`: server web dan API HTTP lokal.
- `python/web/index.html`: UI web sederhana dari server Python.
