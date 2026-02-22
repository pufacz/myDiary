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
  final String deleteEntryTitle;
  final String deleteEntryMessage;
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
  final String deleteTaskTitle;
  final String deleteTaskMessage;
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
  final String exportJSON;
  final String exportJSONSub;
  final String importJSON;
  final String importJSONSub;
  final String exportCSV;
  final String exportCSVSub;
  final String importCSV;
  final String importCSVSub;
  final String exportICS;
  final String exportICSSub;
  final String exportFooter;
  final String importDialogTitle;
  final String importDialogContent;
  final String importReplace;
  final String importMerge;
  final String importSavedPrefix;
  final String csvSavedPrefix;
  final String icsSavedPrefix;
  final String noTasksToExport;
  final String noBackupFile;
  final String invalidJSON;
  final String importSummaryPrefix;
  final String importSummaryNotes;
  final String importSummaryTasks;
  final String importSummarySkipped;
  final String errorJSONPrefix;
  final String errorCSVPrefix;
  final String errorICSPrefix;
  final String csvNotRecognized;
  final String csvImported;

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
    required this.deleteEntryTitle,
    required this.deleteEntryMessage,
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
    required this.deleteTaskTitle,
    required this.deleteTaskMessage,
    required this.taskPriorityHigh,
    required this.taskPriorityMedium,
    required this.taskPriorityLow,
    required this.taskPriorityLabel,
    required this.taskDateLabel,
    required this.taskTitleLabel,
    required this.taskFormErrorTitle,
    required this.exportSectionTitle,
    required this.exportSectionSubtitle,
    required this.exportJSON,
    required this.exportJSONSub,
    required this.importJSON,
    required this.importJSONSub,
    required this.exportCSV,
    required this.exportCSVSub,
    required this.importCSV,
    required this.importCSVSub,
    required this.exportICS,
    required this.exportICSSub,
    required this.exportFooter,
    required this.importDialogTitle,
    required this.importDialogContent,
    required this.importReplace,
    required this.importMerge,
    required this.importSavedPrefix,
    required this.csvSavedPrefix,
    required this.icsSavedPrefix,
    required this.noTasksToExport,
    required this.noBackupFile,
    required this.invalidJSON,
    required this.importSummaryPrefix,
    required this.importSummaryNotes,
    required this.importSummaryTasks,
    required this.importSummarySkipped,
    required this.errorJSONPrefix,
    required this.errorCSVPrefix,
    required this.errorICSPrefix,
    required this.csvNotRecognized,
    required this.csvImported,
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
  });

  /// Maps DB-stored Polish priority value to translated display string.
  String translatePriority(String dbValue) {
    switch (dbValue) {
      case 'Ważne':
        return taskPriorityHigh;
      case 'Średnie':
        return taskPriorityMedium;
      case 'Niskie':
        return taskPriorityLow;
      default:
        return dbValue;
    }
  }

  String buildImportSummary(int notes, int tasks, int skipped) {
    var s = '$importSummaryPrefix $notes $importSummaryNotes, $tasks $importSummaryTasks';
    if (skipped > 0) s += ' ($importSummarySkipped $skipped)';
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
    deleteEntryTitle: 'Usuń wpis',
    deleteEntryMessage: 'Czy na pewno chcesz usunąć ten wpis?',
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
    deleteTaskTitle: 'Usuń zadanie',
    deleteTaskMessage: 'Czy na pewno chcesz usunąć to zadanie?',
    taskPriorityHigh: 'Ważne',
    taskPriorityMedium: 'Średnie',
    taskPriorityLow: 'Niskie',
    taskPriorityLabel: 'Priorytet',
    taskDateLabel: 'Termin',
    taskTitleLabel: 'Treść Zadania',
    taskFormErrorTitle: 'Proszę podać treść zadania',
    exportSectionTitle: 'Eksportuj Twoje Dane',
    exportSectionSubtitle: 'Utwórz kopię zapasową lub podziel się swoimi wspomnieniami',
    exportJSON: 'Eksportuj do JSON',
    exportJSONSub: 'Zapisz kopię w pamięci urządzenia',
    importJSON: 'Importuj z JSON',
    importJSONSub: 'Przywróć kopię zapasową',
    exportCSV: 'Eksportuj do CSV',
    exportCSVSub: 'Otwórz w Excelu (notes.csv, tasks.csv)',
    importCSV: 'Importuj z CSV',
    importCSVSub: 'Przywróć z plików CSV',
    exportICS: 'Eksportuj do ICS',
    exportICSSub: 'Zaimportuj zadania do kalendarza',
    exportFooter: 'Pliki będą zapisane w folderze aplikacji.',
    importDialogTitle: 'Import danych',
    importDialogContent:
        'Jak chcesz zaimportować dane?\n\n'
        '• Zastąp — usuwa istniejące dane i importuje kopię\n'
        '• Scal — dodaje dane z kopii do istniejących',
    importReplace: 'Zastąp',
    importMerge: 'Scal',
    importSavedPrefix: 'Zapisano kopię w: ',
    csvSavedPrefix: 'Zapisano CSV w: ',
    icsSavedPrefix: 'Zapisano ICS w: ',
    noTasksToExport: 'Brak zadań do eksportu.',
    noBackupFile: 'Brak pliku kopii zapasowej (memory_diary_backup.json)',
    invalidJSON: 'Nieprawidłowy format pliku JSON',
    importSummaryPrefix: 'Zaimportowano:',
    importSummaryNotes: 'wpisów',
    importSummaryTasks: 'zadań',
    importSummarySkipped: 'pominięto',
    errorJSONPrefix: 'Błąd eksportu JSON: ',
    errorCSVPrefix: 'Błąd eksportu CSV: ',
    errorICSPrefix: 'Błąd eksportu ICS: ',
    csvNotRecognized: 'Nie rozpoznano plików (nazwa musi zawierać "notes" lub "tasks")',
    csvImported: 'Pomyślnie zaimportowano wybrane pliki CSV!',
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
    deleteEntryTitle: 'Delete entry',
    deleteEntryMessage: 'Are you sure you want to delete this entry?',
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
    deleteTaskTitle: 'Delete task',
    deleteTaskMessage: 'Are you sure you want to delete this task?',
    taskPriorityHigh: 'Important',
    taskPriorityMedium: 'Medium',
    taskPriorityLow: 'Low',
    taskPriorityLabel: 'Priority',
    taskDateLabel: 'Due date',
    taskTitleLabel: 'Task title',
    taskFormErrorTitle: 'Please enter a task title',
    exportSectionTitle: 'Export Your Data',
    exportSectionSubtitle: 'Create a backup or share your memories',
    exportJSON: 'Export to JSON',
    exportJSONSub: 'Save a backup to device storage',
    importJSON: 'Import from JSON',
    importJSONSub: 'Restore a backup',
    exportCSV: 'Export to CSV',
    exportCSVSub: 'Open in Excel (notes.csv, tasks.csv)',
    importCSV: 'Import from CSV',
    importCSVSub: 'Restore from CSV files',
    exportICS: 'Export to ICS',
    exportICSSub: 'Import tasks into your calendar',
    exportFooter: 'Files will be saved in the app folder.',
    importDialogTitle: 'Import data',
    importDialogContent:
        'How do you want to import data?\n\n'
        '• Replace — deletes existing data and imports the backup\n'
        '• Merge — adds data from the backup to existing data',
    importReplace: 'Replace',
    importMerge: 'Merge',
    importSavedPrefix: 'Backup saved to: ',
    csvSavedPrefix: 'CSV saved to: ',
    icsSavedPrefix: 'ICS saved to: ',
    noTasksToExport: 'No tasks to export.',
    noBackupFile: 'No backup file found (memory_diary_backup.json)',
    invalidJSON: 'Invalid JSON file format',
    importSummaryPrefix: 'Imported:',
    importSummaryNotes: 'entries',
    importSummaryTasks: 'tasks',
    importSummarySkipped: 'skipped',
    errorJSONPrefix: 'JSON export error: ',
    errorCSVPrefix: 'CSV export error: ',
    errorICSPrefix: 'ICS export error: ',
    csvNotRecognized: 'Files not recognized (name must contain "notes" or "tasks")',
    csvImported: 'Selected CSV files imported successfully!',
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
    deleteEntryTitle: 'Eliminar entrada',
    deleteEntryMessage: '¿Estás seguro de que quieres eliminar esta entrada?',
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
    deleteTaskTitle: 'Eliminar tarea',
    deleteTaskMessage: '¿Estás seguro de que quieres eliminar esta tarea?',
    taskPriorityHigh: 'Importante',
    taskPriorityMedium: 'Media',
    taskPriorityLow: 'Baja',
    taskPriorityLabel: 'Prioridad',
    taskDateLabel: 'Fecha límite',
    taskTitleLabel: 'Título de tarea',
    taskFormErrorTitle: 'Por favor introduce un título de tarea',
    exportSectionTitle: 'Exportar tus datos',
    exportSectionSubtitle: 'Crea una copia de seguridad o comparte tus recuerdos',
    exportJSON: 'Exportar a JSON',
    exportJSONSub: 'Guardar copia en el dispositivo',
    importJSON: 'Importar desde JSON',
    importJSONSub: 'Restaurar copia de seguridad',
    exportCSV: 'Exportar a CSV',
    exportCSVSub: 'Abrir en Excel (notes.csv, tasks.csv)',
    importCSV: 'Importar desde CSV',
    importCSVSub: 'Restaurar desde archivos CSV',
    exportICS: 'Exportar a ICS',
    exportICSSub: 'Importar tareas al calendario',
    exportFooter: 'Los archivos se guardarán en la carpeta de la aplicación.',
    importDialogTitle: 'Importar datos',
    importDialogContent:
        '¿Cómo quieres importar los datos?\n\n'
        '• Reemplazar — elimina los datos existentes e importa la copia\n'
        '• Combinar — añade datos de la copia a los existentes',
    importReplace: 'Reemplazar',
    importMerge: 'Combinar',
    importSavedPrefix: 'Copia guardada en: ',
    csvSavedPrefix: 'CSV guardado en: ',
    icsSavedPrefix: 'ICS guardado en: ',
    noTasksToExport: 'No hay tareas para exportar.',
    noBackupFile: 'No se encontró el archivo de copia de seguridad',
    invalidJSON: 'Formato de archivo JSON inválido',
    importSummaryPrefix: 'Importado:',
    importSummaryNotes: 'entradas',
    importSummaryTasks: 'tareas',
    importSummarySkipped: 'omitido',
    errorJSONPrefix: 'Error al exportar JSON: ',
    errorCSVPrefix: 'Error al exportar CSV: ',
    errorICSPrefix: 'Error al exportar ICS: ',
    csvNotRecognized: 'Archivos no reconocidos (el nombre debe contener "notes" o "tasks")',
    csvImported: '¡Archivos CSV importados correctamente!',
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
  );
}
