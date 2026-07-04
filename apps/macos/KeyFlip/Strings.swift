import Foundation

enum S {
    static let appName = "KeyFlip"

    // Menu
    static let active = "KeyFlip активен"
    static let activeHint = "Выделите текст и нажмите Option (⌥)"
    static let fallbackMode = "Режим без мониторинга ввода (только Универсальный доступ)"
    static let monitoringFailed = "Не удалось запустить мониторинг"
    static let monitoringFailedHint = "Закройте KeyFlip (⌘Q) и откройте снова после выдачи разрешений."
    static let permissionsRequired = "Нужны разрешения"
    static let accessibilityOff = "Универсальный доступ выключен для этого файла"
    static let revealInFinder = "Показать в Finder…"
    static let openAccessibility = "Открыть настройки Универсального доступа…"
    static let dragAppHint = "Удалите старые KeyFlip из списка и перетащите этот файл:"
    static let inputMonitoringOptional = "Мониторинг ввода необязателен (улучшает реакцию на Option)"
    static let openInputMonitoring = "Открыть настройки мониторинга ввода…"
    static let afterGranting = "После выдачи разрешений подождите или нажмите «Обновить»."
    static let refreshPermissions = "Обновить разрешения"
    static let convertNow = "Конвертировать выделение"
    static let showDebugLog = "Показать журнал отладки"
    static let about = "О программе KeyFlip"
    static let quit = "Выйти из KeyFlip"

    // Alert
    static let alertTitle = "KeyFlip нужен Универсальный доступ"
    static func alertBody(path: String) -> String {
        """
        Универсальный доступ не включён для этой копии KeyFlip.

        macOS привязывает разрешение к конкретному файлу приложения. Переключатель может быть включён для другой копии (например, из DerivedData).

        1. Нажмите «Показать в Finder»
        2. Системные настройки → Конфиденциальность и безопасность → Универсальный доступ
        3. Удалите все KeyFlip из списка и перетащите приложение из Finder
        4. Полностью закройте KeyFlip (⌘Q) и откройте снова

        Рекомендуется установить в /Applications:
        ./install_app.sh — тогда путь не меняется при пересборке.

        Путь приложения:
        \(path)
        """
    }
    static let alertReveal = "Показать в Finder"
    static let alertOpenSettings = "Открыть настройки"
    static let alertLater = "Позже"

    // About
    static let aboutCredits = "Открытая альтернатива Punto Switcher"
}
