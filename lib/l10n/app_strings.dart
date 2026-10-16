import 'package:intl/intl.dart';

import '../models/task.dart';

enum AppLanguage { polish, english, spanish }

class AppStrings {
  final String languageName;

  // General
  final String cancel;
  final String save;
  final String delete;
  final String yes;

  // AppBar titles
  final String appTitle;
  final String settingsTitle;
  final String newNoteTitle;
  final String editNoteTitle;
  final String newTaskTitle;
  final String editTaskTitle;

  // Bottom nav
  final String tabDiary;
  final String tabMemories;
  final String tabTasks;
  final String tabExport;

  // Diary screen
  final String diaryEmpty;
  final String importantTasks;
  final String goToTasks;
  final String today;
  final String tomorrow;

  // Add/Edit note screen
  final String fieldTitle;
  final String fieldContent;
  final String noteDateLabel;
  final String changeDate;
  final String generateTitleBtn;
  final String expandAIBtn;
  final String addPhoto;
  final String addMorePhotos;
  final String formErrorTitle;
  final String formErrorContent;
  final String aiEmptyTitle;
  final String aiEmptyExpand;
  final String aiError;

  // AI expand sheet
  final String chooseVersion;
  final String original;
  final String versionPrefix;
  final String apply;

  // Memories screen
  final String memoriesEmpty;
  final String memoriesSameDay;
  final String memoriesSameMonth;

  // Tasks screen
  final String tasksEmpty;
  final String taskPriorityHigh;
  final String taskPriorityMedium;
  final String taskPriorityLow;
  final String taskPriorityLabel;
  final String taskDateLabel;
  final String taskTitleLabel;
  final String taskFormErrorTitle;

  // Export screen
  final String exportSectionTitle;
  final String exportSectionSubtitle;
  final String exportCSV;
  final String exportCSVSub;
  final String exportICS;
  final String exportICSSub;
  final String exportFooter;
  final String importDialogTitle;
  final String importReplace;
  final String importMerge;
  final String noTasksToExport;
  final String importSummaryPrefix;
  final String importSummaryNotes;
  final String importSummaryTasks;
  final String errorCSVPrefix;
  final String errorICSPrefix;

  // Settings screen
  final String settingsAISection;
  final String settingsAPIKeyHint;
  final String saveAPIKeyBtn;
  final String apiKeySavedMsg;
  final String apiKeyInvalidMsg;
  final String networkErrorMsg;
  final String enterAPIKeyMsg;
  final String settingsLanguageSection;
  final String settingsColorsSection;

  // Writing style section
  final String settingsWritingStyleSection;
  final List<String> writingStyleNames;
  final List<String> writingStyleDescriptions;

  // Color theme names (5 entries matching SettingsProvider.colorThemes)
  final List<String> colorThemeNames;

  // AI language instruction appended to prompts
  final String aiLanguageInstruction;

  // Backup, restore and photo date (added with the ZIP backup)
  final String usePhotoDate;
  final String backupCreate;
  final String backupCreateSub;
  final String backupRestore;
  final String backupRestoreSub;
  final String backupRestoreLegacy;
  final String backupRestoreLegacySub;
  final String lastBackupPrefix;
  final String noBackupYet;
  final String saveTo;
  final String share;
  final String backupSaved;
  final String csvSaved;
  final String errorBackupPrefix;
  final String backupNotValid;
  final String backupNewerVersion;
  final String backupEmpty;
  final String restoreBackupFrom;
  final String restoreBackupUndated;
  final String labelEntries;
  final String labelPhotos;
  final String labelMissingPhotos;
  final String labelUnreadable;
  final String restoreCurrent;
  final String restoreModesHint;
  final String importSummaryAlreadyPresent;

  // Reading, editing, tasks and reminders (phases 2 and 3)
  final String localeCode;
  final String undo;
  final String entryDeleted;
  final String taskDeleted;
  final String taskCompleted;
  final String markDone;
  final String discardChangesTitle;
  final String discardChangesMessage;
  final String discard;
  final String keepEditing;
  final String fromGallery;
  final String takePhoto;
  final String photoReorderHint;
  final String tasksOverdue;
  final String tasksUpcoming;
  final String tasksDone;
  final String reminderLabel;
  final String reminderNone;
  final String setReminder;
  final String removeReminder;
  final String reminderInPast;
  final String notificationsBlocked;
  final String notificationChannelName;
  final String icsSaved;

  const AppStrings._({
    required this.languageName,
    required this.cancel,
    required this.save,
    required this.delete,
    required this.yes,
    required this.appTitle,
    required this.settingsTitle,
    required this.newNoteTitle,
    required this.editNoteTitle,
    required this.newTaskTitle,
    required this.editTaskTitle,
    required this.tabDiary,
    required this.tabMemories,
    required this.tabTasks,
    required this.tabExport,
    required this.diaryEmpty,
    required this.importantTasks,
    required this.goToTasks,
    required this.today,
    required this.tomorrow,
    required this.fieldTitle,
    required this.fieldContent,
    required this.noteDateLabel,
    required this.changeDate,
    required this.generateTitleBtn,
    required this.expandAIBtn,
    required this.addPhoto,
    required this.addMorePhotos,
    required this.formErrorTitle,
    required this.formErrorContent,
    required this.aiEmptyTitle,
    required this.aiEmptyExpand,
    required this.aiError,
    required this.chooseVersion,
    required this.original,
    required this.versionPrefix,
    required this.apply,
    required this.memoriesEmpty,
    required this.memoriesSameDay,
    required this.memoriesSameMonth,
    required this.tasksEmpty,
    required this.taskPriorityHigh,
    required this.taskPriorityMedium,
    required this.taskPriorityLow,
    required this.taskPriorityLabel,
    required this.taskDateLabel,
    required this.taskTitleLabel,
    required this.taskFormErrorTitle,
    required this.exportSectionTitle,
    required this.exportSectionSubtitle,
    required this.exportCSV,
    required this.exportCSVSub,
    required this.exportICS,
    required this.exportICSSub,
    required this.exportFooter,
    required this.importDialogTitle,
    required this.importReplace,
    required this.importMerge,
    required this.noTasksToExport,
    required this.importSummaryPrefix,
    required this.importSummaryNotes,
    required this.importSummaryTasks,
    required this.errorCSVPrefix,
    required this.errorICSPrefix,
    required this.settingsAISection,
    required this.settingsAPIKeyHint,
    required this.saveAPIKeyBtn,
    required this.apiKeySavedMsg,
    required this.apiKeyInvalidMsg,
    required this.networkErrorMsg,
    required this.enterAPIKeyMsg,
    required this.settingsLanguageSection,
    required this.settingsColorsSection,
    required this.settingsWritingStyleSection,
    required this.writingStyleNames,
    required this.writingStyleDescriptions,
    required this.colorThemeNames,
    required this.aiLanguageInstruction,
    required this.usePhotoDate,
    required this.backupCreate,
    required this.backupCreateSub,
    required this.backupRestore,
    required this.backupRestoreSub,
    required this.backupRestoreLegacy,
    required this.backupRestoreLegacySub,
    required this.lastBackupPrefix,
    required this.noBackupYet,
    required this.saveTo,
    required this.share,
    required this.backupSaved,
    required this.csvSaved,
    required this.errorBackupPrefix,
    required this.backupNotValid,
    required this.backupNewerVersion,
    required this.backupEmpty,
    required this.restoreBackupFrom,
    required this.restoreBackupUndated,
    required this.labelEntries,
    required this.labelPhotos,
    required this.labelMissingPhotos,
    required this.labelUnreadable,
    required this.restoreCurrent,
    required this.restoreModesHint,
    required this.importSummaryAlreadyPresent,
    required this.localeCode,
    required this.undo,
    required this.entryDeleted,
    required this.taskDeleted,
    required this.taskCompleted,
    required this.markDone,
    required this.discardChangesTitle,
    required this.discardChangesMessage,
    required this.discard,
    required this.keepEditing,
    required this.fromGallery,
    required this.takePhoto,
    required this.photoReorderHint,
    required this.tasksOverdue,
    required this.tasksUpcoming,
    required this.tasksDone,
    required this.reminderLabel,
    required this.reminderNone,
    required this.setReminder,
    required this.removeReminder,
    required this.reminderInPast,
    required this.notificationsBlocked,
    required this.notificationChannelName,
    required this.icsSaved,
  });

  String translatePriority(TaskPriority priority) => switch (priority) {
        TaskPriority.high => taskPriorityHigh,
        TaskPriority.medium => taskPriorityMedium,
        TaskPriority.low => taskPriorityLow,
      };

  /// "wtorek, 14 października 2026"
  String formatLongDate(DateTime date) =>
      DateFormat.yMMMMEEEEd(localeCode).format(date);

  /// "wt., 14 paź 2026"
  String formatShortDate(DateTime date) =>
      DateFormat.yMMMEd(localeCode).format(date);

  String buildImportSummary(int notes, int tasks, int alreadyPresent) {
    var s = '$importSummaryPrefix $notes $importSummaryNotes, $tasks $importSummaryTasks';
    if (alreadyPresent > 0) {
      s += ' ($importSummaryAlreadyPresent: $alreadyPresent)';
    }
    return s;
  }

  static AppStrings of(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.polish:
        return _pl;
      case AppLanguage.english:
        return _en;
      case AppLanguage.spanish:
        return _es;
    }
  }

  // ─── POLISH ─────────────────────────────────────────────────────────────────
  static const _pl = AppStrings._(
    languageName: 'Polski',
    cancel: 'Anuluj',
    save: 'Zapisz',
    delete: 'Usuń',
    yes: 'Tak',
    appTitle: 'Memory Diary & Planner',
    settingsTitle: 'Ustawienia',
    newNoteTitle: 'Nowy Wpis',
    editNoteTitle: 'Edytuj Wpis',
    newTaskTitle: 'Nowe Zadanie',
    editTaskTitle: 'Edytuj Zadanie',
    tabDiary: 'Pamiętnik',
    tabMemories: 'Wspomnienia',
    tabTasks: 'Zadania',
    tabExport: 'Eksport',
    diaryEmpty: 'Brak wpisów. Dodaj pierwszy!',
    importantTasks: 'Ważne zadania',
    goToTasks: 'przejdź do zadań',
    today: 'Dziś',
    tomorrow: 'Jutro',
    fieldTitle: 'Tytuł',
    fieldContent: 'Treść',
    noteDateLabel: 'Data',
    changeDate: 'Zmień datę',
    generateTitleBtn: 'Generuj Tytuł',
    expandAIBtn: 'Rozwiń (AI)',
    addPhoto: 'Dodaj zdjęcia',
    addMorePhotos: 'Dodaj więcej zdjęć',
    formErrorTitle: 'Proszę podać tytuł',
    formErrorContent: 'Proszę wpisać treść',
    aiEmptyTitle: 'Wpisz treść notatki, aby wygenerować tytuł.',
    aiEmptyExpand: 'Wpisz treść notatki, aby ją rozwinąć.',
    aiError: 'Błąd AI',
    chooseVersion: 'Wybierz wersję',
    original: 'Oryginał',
    versionPrefix: 'Wersja',
    apply: 'Zastosuj',
    memoriesEmpty: 'Brak wspomnień z tego okresu w przeszłości.',
    memoriesSameDay: 'W tym dniu w przeszłości',
    memoriesSameMonth: 'W tym miesiącu w przeszłości',
    tasksEmpty: 'Brak zadań. Zaplanuj coś!',
    taskPriorityHigh: 'Ważne',
    taskPriorityMedium: 'Średnie',
    taskPriorityLow: 'Niskie',
    taskPriorityLabel: 'Priorytet',
    taskDateLabel: 'Termin',
    taskTitleLabel: 'Treść Zadania',
    taskFormErrorTitle: 'Proszę podać treść zadania',
    exportSectionTitle: 'Eksportuj Twoje Dane',
    exportSectionSubtitle: 'Utwórz kopię zapasową lub podziel się swoimi wspomnieniami',
    exportCSV: 'Eksportuj do CSV',
    exportCSVSub: 'Otwórz w Excelu (notes.csv, tasks.csv)',
    exportICS: 'Eksportuj do ICS',
    exportICSSub: 'Otwarte zadania jako wydarzenia całodniowe',
    exportFooter: 'Kopia zawiera wszystkie wpisy, zadania i zdjęcia. Przechowuj ją poza telefonem.',
    importDialogTitle: 'Przywracanie kopii',
    importReplace: 'Zastąp',
    importMerge: 'Scal',
    noTasksToExport: 'Brak otwartych zadań do eksportu.',
    importSummaryPrefix: 'Zaimportowano:',
    importSummaryNotes: 'wpisów',
    importSummaryTasks: 'zadań',
    errorCSVPrefix: 'Błąd eksportu CSV: ',
    errorICSPrefix: 'Błąd eksportu ICS: ',
    settingsAISection: 'Konfiguracja AI',
    settingsAPIKeyHint: 'Aby korzystać z funkcji AI, wprowadź swój klucz API Google Gemini.',
    saveAPIKeyBtn: 'Zapisz Klucz API',
    apiKeySavedMsg: 'Klucz API zapisany pomyślnie',
    apiKeyInvalidMsg: 'Nieprawidłowy klucz API. Sprawdź i spróbuj ponownie.',
    networkErrorMsg: 'Błąd sieci. Sprawdź połączenie i spróbuj ponownie.',
    enterAPIKeyMsg: 'Wprowadź klucz API',
    settingsLanguageSection: 'Język',
    settingsColorsSection: 'Motyw kolorów',
    settingsWritingStyleSection: 'Styl rozwinięcia AI',
    writingStyleNames: ['Narracyjny', 'Refleksyjny', 'Poetycki', 'Zwięzły', 'Dziennikarski'],
    writingStyleDescriptions: [
      'Żywy, pełen szczegółów i emocji',
      'Przemyślany, głęboki, osobisty',
      'Liryczny, metaforyczny, obrazowy',
      'Krótki, treściwy, każde słowo ważne',
      'Precyzyjny, faktyczny, klarowny',
    ],
    colorThemeNames: ['Fioletowy', 'Niebieski', 'Zielony', 'Pomarańczowy', 'Czerwony'],
    aiLanguageInstruction: 'Odpowiedz w języku polskim.',
    usePhotoDate: 'Użyć daty zdjęcia',
    backupCreate: 'Utwórz kopię zapasową',
    backupCreateSub: 'Jeden plik ZIP: wpisy, zadania i zdjęcia',
    backupRestore: 'Przywróć kopię zapasową',
    backupRestoreSub: 'Wybierz plik kopii (.zip)',
    backupRestoreLegacy: 'Przywróć starą kopię JSON',
    backupRestoreLegacySub: 'Kopia z poprzedniej wersji aplikacji (bez zdjęć)',
    lastBackupPrefix: 'Ostatnia kopia: ',
    noBackupYet: 'Nie utworzono jeszcze kopii zapasowej',
    saveTo: 'Zapisz w…',
    share: 'Udostępnij…',
    backupSaved: 'Kopia zapasowa zapisana',
    csvSaved: 'Zapisano pliki CSV',
    errorBackupPrefix: 'Błąd kopii zapasowej: ',
    backupNotValid: 'To nie jest prawidłowy plik kopii zapasowej.',
    backupNewerVersion:
        'Tę kopię utworzono w nowszej wersji aplikacji. Najpierw zaktualizuj aplikację.',
    backupEmpty: 'Kopia nie zawiera żadnych danych.',
    restoreBackupFrom: 'Kopia z',
    restoreBackupUndated: 'Zawartość kopii',
    labelEntries: 'Wpisy',
    labelPhotos: 'Zdjęcia',
    labelMissingPhotos: 'Brakujące zdjęcia',
    labelUnreadable: 'Nieczytelne pozycje (zostaną pominięte)',
    restoreCurrent: 'Obecnie w pamiętniku',
    restoreModesHint:
        '• Zastąp — usuwa obecne dane i wczytuje kopię\n• Scal — dodaje tylko to, czego jeszcze nie ma',
    importSummaryAlreadyPresent: 'już istniało',
    localeCode: 'pl',
    undo: 'Cofnij',
    entryDeleted: 'Wpis usunięty',
    taskDeleted: 'Zadanie usunięte',
    taskCompleted: 'Zadanie zrobione',
    markDone: 'Oznacz jako zrobione',
    discardChangesTitle: 'Odrzucić zmiany?',
    discardChangesMessage: 'Niezapisane zmiany zostaną utracone.',
    discard: 'Odrzuć',
    keepEditing: 'Edytuj dalej',
    fromGallery: 'Z galerii',
    takePhoto: 'Zrób zdjęcie',
    photoReorderHint: 'Przytrzymaj zdjęcie, aby zmienić kolejność',
    tasksOverdue: 'Zaległe',
    tasksUpcoming: 'Nadchodzące',
    tasksDone: 'Zrobione',
    reminderLabel: 'Przypomnienie',
    reminderNone: 'Brak',
    setReminder: 'Ustaw',
    removeReminder: 'Usuń przypomnienie',
    reminderInPast: 'Ta godzina już minęła — przypomnienie się nie pojawi.',
    notificationsBlocked:
        'Powiadomienia są wyłączone dla tej aplikacji. Włącz je w ustawieniach telefonu, aby dostać przypomnienie.',
    notificationChannelName: 'Przypomnienia o zadaniach',
    icsSaved: 'Zapisano plik kalendarza',
  );

  // ─── ENGLISH ────────────────────────────────────────────────────────────────
  static const _en = AppStrings._(
    languageName: 'English',
    cancel: 'Cancel',
    save: 'Save',
    delete: 'Delete',
    yes: 'Yes',
    appTitle: 'Memory Diary & Planner',
    settingsTitle: 'Settings',
    newNoteTitle: 'New Entry',
    editNoteTitle: 'Edit Entry',
    newTaskTitle: 'New Task',
    editTaskTitle: 'Edit Task',
    tabDiary: 'Diary',
    tabMemories: 'Memories',
    tabTasks: 'Tasks',
    tabExport: 'Export',
    diaryEmpty: 'No entries yet. Add your first!',
    importantTasks: 'Important tasks',
    goToTasks: 'go to tasks',
    today: 'Today',
    tomorrow: 'Tomorrow',
    fieldTitle: 'Title',
    fieldContent: 'Content',
    noteDateLabel: 'Date',
    changeDate: 'Change date',
    generateTitleBtn: 'Generate Title',
    expandAIBtn: 'Expand (AI)',
    addPhoto: 'Add photos',
    addMorePhotos: 'Add more photos',
    formErrorTitle: 'Please enter a title',
    formErrorContent: 'Please enter content',
    aiEmptyTitle: 'Enter note content to generate a title.',
    aiEmptyExpand: 'Enter note content to expand it.',
    aiError: 'AI Error',
    chooseVersion: 'Choose version',
    original: 'Original',
    versionPrefix: 'Version',
    apply: 'Apply',
    memoriesEmpty: 'No memories from this period in the past.',
    memoriesSameDay: 'On this day in the past',
    memoriesSameMonth: 'This month in the past',
    tasksEmpty: 'No tasks yet. Plan something!',
    taskPriorityHigh: 'Important',
    taskPriorityMedium: 'Medium',
    taskPriorityLow: 'Low',
    taskPriorityLabel: 'Priority',
    taskDateLabel: 'Due date',
    taskTitleLabel: 'Task title',
    taskFormErrorTitle: 'Please enter a task title',
    exportSectionTitle: 'Export Your Data',
    exportSectionSubtitle: 'Create a backup or share your memories',
    exportCSV: 'Export to CSV',
    exportCSVSub: 'Open in Excel (notes.csv, tasks.csv)',
    exportICS: 'Export to ICS',
    exportICSSub: 'Open tasks as all-day events',
    exportFooter: 'A backup contains all entries, tasks and photos. Keep a copy outside this phone.',
    importDialogTitle: 'Restore backup',
    importReplace: 'Replace',
    importMerge: 'Merge',
    noTasksToExport: 'No open tasks to export.',
    importSummaryPrefix: 'Imported:',
    importSummaryNotes: 'entries',
    importSummaryTasks: 'tasks',
    errorCSVPrefix: 'CSV export error: ',
    errorICSPrefix: 'ICS export error: ',
    settingsAISection: 'AI Configuration',
    settingsAPIKeyHint: 'To use AI features, enter your Google Gemini API key.',
    saveAPIKeyBtn: 'Save API Key',
    apiKeySavedMsg: 'API key saved successfully',
    apiKeyInvalidMsg: 'Invalid API key. Please check and try again.',
    networkErrorMsg: 'Network error. Check your connection and try again.',
    enterAPIKeyMsg: 'Enter API key',
    settingsLanguageSection: 'Language',
    settingsColorsSection: 'Color theme',
    settingsWritingStyleSection: 'AI Writing Style',
    writingStyleNames: ['Narrative', 'Reflective', 'Poetic', 'Concise', 'Journalistic'],
    writingStyleDescriptions: [
      'Vivid, story-like, rich in detail',
      'Thoughtful, deep, personal',
      'Lyrical, metaphorical, imagery-driven',
      'Brief, impactful, every word counts',
      'Precise, factual, clear structure',
    ],
    colorThemeNames: ['Purple', 'Blue', 'Green', 'Orange', 'Red'],
    aiLanguageInstruction: 'Respond in English.',
    usePhotoDate: 'Use photo date',
    backupCreate: 'Create backup',
    backupCreateSub: 'One ZIP file: entries, tasks and photos',
    backupRestore: 'Restore backup',
    backupRestoreSub: 'Choose a backup file (.zip)',
    backupRestoreLegacy: 'Restore old JSON backup',
    backupRestoreLegacySub: 'Backup from an earlier app version (no photos)',
    lastBackupPrefix: 'Last backup: ',
    noBackupYet: 'No backup created yet',
    saveTo: 'Save to…',
    share: 'Share…',
    backupSaved: 'Backup saved',
    csvSaved: 'CSV files saved',
    errorBackupPrefix: 'Backup error: ',
    backupNotValid: 'This is not a valid backup file.',
    backupNewerVersion:
        'This backup was made by a newer version of the app. Update the app first.',
    backupEmpty: 'The backup contains no data.',
    restoreBackupFrom: 'Backup from',
    restoreBackupUndated: 'Backup contents',
    labelEntries: 'Entries',
    labelPhotos: 'Photos',
    labelMissingPhotos: 'Missing photos',
    labelUnreadable: 'Unreadable items (will be skipped)',
    restoreCurrent: 'Currently in the diary',
    restoreModesHint:
        '• Replace — deletes current data and loads the backup\n• Merge — adds only what is not there yet',
    importSummaryAlreadyPresent: 'already present',
    localeCode: 'en',
    undo: 'Undo',
    entryDeleted: 'Entry deleted',
    taskDeleted: 'Task deleted',
    taskCompleted: 'Task done',
    markDone: 'Mark as done',
    discardChangesTitle: 'Discard changes?',
    discardChangesMessage: 'Your unsaved changes will be lost.',
    discard: 'Discard',
    keepEditing: 'Keep editing',
    fromGallery: 'From gallery',
    takePhoto: 'Take a photo',
    photoReorderHint: 'Long-press a photo to reorder',
    tasksOverdue: 'Overdue',
    tasksUpcoming: 'Upcoming',
    tasksDone: 'Done',
    reminderLabel: 'Reminder',
    reminderNone: 'None',
    setReminder: 'Set',
    removeReminder: 'Remove reminder',
    reminderInPast:
        'That time has already passed, so no reminder will be shown.',
    notificationsBlocked:
        'Notifications are turned off for this app. Turn them on in the phone settings to get the reminder.',
    notificationChannelName: 'Task reminders',
    icsSaved: 'Calendar file saved',
  );

  // ─── SPANISH ────────────────────────────────────────────────────────────────
  static const _es = AppStrings._(
    languageName: 'Español',
    cancel: 'Cancelar',
    save: 'Guardar',
    delete: 'Eliminar',
    yes: 'Sí',
    appTitle: 'Memory Diary & Planner',
    settingsTitle: 'Configuración',
    newNoteTitle: 'Nueva Entrada',
    editNoteTitle: 'Editar Entrada',
    newTaskTitle: 'Nueva Tarea',
    editTaskTitle: 'Editar Tarea',
    tabDiary: 'Diario',
    tabMemories: 'Recuerdos',
    tabTasks: 'Tareas',
    tabExport: 'Exportar',
    diaryEmpty: 'Sin entradas. ¡Añade la primera!',
    importantTasks: 'Tareas importantes',
    goToTasks: 'ir a tareas',
    today: 'Hoy',
    tomorrow: 'Mañana',
    fieldTitle: 'Título',
    fieldContent: 'Contenido',
    noteDateLabel: 'Fecha',
    changeDate: 'Cambiar fecha',
    generateTitleBtn: 'Generar título',
    expandAIBtn: 'Expandir (IA)',
    addPhoto: 'Añadir fotos',
    addMorePhotos: 'Añadir más fotos',
    formErrorTitle: 'Por favor introduce un título',
    formErrorContent: 'Por favor introduce contenido',
    aiEmptyTitle: 'Escribe el contenido de la nota para generar un título.',
    aiEmptyExpand: 'Escribe el contenido de la nota para expandirla.',
    aiError: 'Error de IA',
    chooseVersion: 'Elige una versión',
    original: 'Original',
    versionPrefix: 'Versión',
    apply: 'Aplicar',
    memoriesEmpty: 'Sin recuerdos de este período en el pasado.',
    memoriesSameDay: 'En este día en el pasado',
    memoriesSameMonth: 'Este mes en el pasado',
    tasksEmpty: 'Sin tareas. ¡Planifica algo!',
    taskPriorityHigh: 'Importante',
    taskPriorityMedium: 'Media',
    taskPriorityLow: 'Baja',
    taskPriorityLabel: 'Prioridad',
    taskDateLabel: 'Fecha límite',
    taskTitleLabel: 'Título de tarea',
    taskFormErrorTitle: 'Por favor introduce un título de tarea',
    exportSectionTitle: 'Exportar tus datos',
    exportSectionSubtitle: 'Crea una copia de seguridad o comparte tus recuerdos',
    exportCSV: 'Exportar a CSV',
    exportCSVSub: 'Abrir en Excel (notes.csv, tasks.csv)',
    exportICS: 'Exportar a ICS',
    exportICSSub: 'Tareas pendientes como eventos de día completo',
    exportFooter: 'La copia contiene todas las entradas, tareas y fotos. Guárdala fuera del teléfono.',
    importDialogTitle: 'Restaurar copia',
    importReplace: 'Reemplazar',
    importMerge: 'Combinar',
    noTasksToExport: 'No hay tareas pendientes para exportar.',
    importSummaryPrefix: 'Importado:',
    importSummaryNotes: 'entradas',
    importSummaryTasks: 'tareas',
    errorCSVPrefix: 'Error al exportar CSV: ',
    errorICSPrefix: 'Error al exportar ICS: ',
    settingsAISection: 'Configuración de IA',
    settingsAPIKeyHint: 'Para usar funciones de IA, introduce tu clave API de Google Gemini.',
    saveAPIKeyBtn: 'Guardar clave API',
    apiKeySavedMsg: 'Clave API guardada correctamente',
    apiKeyInvalidMsg: 'Clave API inválida. Comprueba e inténtalo de nuevo.',
    networkErrorMsg: 'Error de red. Comprueba tu conexión e inténtalo de nuevo.',
    enterAPIKeyMsg: 'Introduce la clave API',
    settingsLanguageSection: 'Idioma',
    settingsColorsSection: 'Tema de color',
    settingsWritingStyleSection: 'Estilo de escritura IA',
    writingStyleNames: ['Narrativo', 'Reflexivo', 'Poético', 'Conciso', 'Periodístico'],
    writingStyleDescriptions: [
      'Vívido, narrativo, rico en detalles',
      'Reflexivo, profundo, personal',
      'Lírico, metafórico, lleno de imágenes',
      'Breve, impactante, cada palabra importa',
      'Preciso, factual, estructura clara',
    ],
    colorThemeNames: ['Morado', 'Azul', 'Verde', 'Naranja', 'Rojo'],
    aiLanguageInstruction: 'Responde en español.',
    usePhotoDate: '¿Usar la fecha de la foto',
    backupCreate: 'Crear copia de seguridad',
    backupCreateSub: 'Un archivo ZIP: entradas, tareas y fotos',
    backupRestore: 'Restaurar copia de seguridad',
    backupRestoreSub: 'Elige un archivo de copia (.zip)',
    backupRestoreLegacy: 'Restaurar copia JSON antigua',
    backupRestoreLegacySub: 'Copia de una versión anterior (sin fotos)',
    lastBackupPrefix: 'Última copia: ',
    noBackupYet: 'Aún no se ha creado ninguna copia',
    saveTo: 'Guardar en…',
    share: 'Compartir…',
    backupSaved: 'Copia de seguridad guardada',
    csvSaved: 'Archivos CSV guardados',
    errorBackupPrefix: 'Error de copia de seguridad: ',
    backupNotValid: 'Este no es un archivo de copia válido.',
    backupNewerVersion:
        'Esta copia se creó con una versión más reciente. Actualiza primero la aplicación.',
    backupEmpty: 'La copia no contiene datos.',
    restoreBackupFrom: 'Copia del',
    restoreBackupUndated: 'Contenido de la copia',
    labelEntries: 'Entradas',
    labelPhotos: 'Fotos',
    labelMissingPhotos: 'Fotos que faltan',
    labelUnreadable: 'Elementos ilegibles (se omitirán)',
    restoreCurrent: 'Actualmente en el diario',
    restoreModesHint:
        '• Reemplazar — elimina los datos actuales y carga la copia\n• Combinar — añade solo lo que aún no existe',
    importSummaryAlreadyPresent: 'ya existían',
    localeCode: 'es',
    undo: 'Deshacer',
    entryDeleted: 'Entrada eliminada',
    taskDeleted: 'Tarea eliminada',
    taskCompleted: 'Tarea hecha',
    markDone: 'Marcar como hecha',
    discardChangesTitle: '¿Descartar cambios?',
    discardChangesMessage: 'Se perderán los cambios no guardados.',
    discard: 'Descartar',
    keepEditing: 'Seguir editando',
    fromGallery: 'De la galería',
    takePhoto: 'Hacer una foto',
    photoReorderHint: 'Mantén pulsada una foto para reordenarla',
    tasksOverdue: 'Atrasadas',
    tasksUpcoming: 'Próximas',
    tasksDone: 'Hechas',
    reminderLabel: 'Recordatorio',
    reminderNone: 'Ninguno',
    setReminder: 'Poner',
    removeReminder: 'Quitar recordatorio',
    reminderInPast: 'Esa hora ya pasó, así que no se mostrará el recordatorio.',
    notificationsBlocked:
        'Las notificaciones están desactivadas para esta app. Actívalas en los ajustes del teléfono para recibir el recordatorio.',
    notificationChannelName: 'Recordatorios de tareas',
    icsSaved: 'Archivo de calendario guardado',
  );
}
