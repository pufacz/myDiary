# Memory Diary & Planner

**Rola:** Działaj jako doświadczony programista Flutter. Twoim zadaniem jest stworzenie kompletnego szkieletu aplikacji "Memory Diary & Planner".

## Wymagania Techniczne

- **State Management:** Provider lub Riverpod.
- **Baza danych:** SQLite (`sqflite`) dla wydajnego filtrowania dat.
- **UI:** Material 3, czysty i nowoczesny design.

## Główne Funkcje do zaimplementowania

### 1. Pamiętnik z Notatkami
- Ekran dodawania krótkiej notatki tekstowej.
- Obsługa dodawania zdjęcia (użyj `image_picker`).
- Zapisuj ścieżkę do zdjęcia w bazie danych.

### 2. System Wspomnień (Retro)
Specjalna sekcja, która automatycznie filtruje i wyświetla notatki z lat ubiegłych dla:
- **Tego samego dnia** (np. 1 rok temu, 2 lata temu).
- **Tego samego tygodnia** kalendarzowego.
- **Tego samego miesiąca**.

### 3. To-Do List na przyszłość
- Możliwość zaplanowania zadania na konkretną datę w przyszłości.
- Prosty check-box dla każdego zadania.

### 4. Import/Eksport Kalendarza
- Funkcja eksportu wpisów do formatu **JSON** lub **CSV** (kopia zapasowa).
- Integracja z systemowym kalendarzem (np. przez paczkę `device_calendar` lub generowanie pliku `.ics`).

## Struktura Plików
Poproszę o podzielenie kodu na foldery:
- `models`
- `screens`
- `services` (obsługa bazy danych)
- `providers`