# Распространение KeyFlip (для мейнтейнеров)

## Быстрый релиз

```bash
git tag v0.1.0
git push origin v0.1.0
```

GitHub Actions соберёт `.dmg` и опубликует в [Releases](../../releases).

Локально:

```bash
./apps/macos/build_app.sh
./apps/macos/sign_app.sh      # ad-hoc, если нет сертификата
./apps/macos/create_dmg.sh 0.1.0
```

## Нотаризация Apple (рекомендуется для пользователей)

Без нотаризации macOS показывает предупреждение Gatekeeper при первом запуске.

Нужно:

1. Apple Developer Program ($99/год)
2. Сертификат **Developer ID Application**
3. Секреты в GitHub → Settings → Secrets → Actions:

| Secret | Описание |
|--------|----------|
| `APPLE_CERTIFICATE_BASE64` | Экспорт `.p12` в base64: `base64 -i cert.p12 \| pbcopy` |
| `APPLE_CERTIFICATE_PASSWORD` | Пароль от `.p12` |
| `APPLE_SIGNING_IDENTITY` | Точное имя, напр. `Developer ID Application: Name (TEAMID)` |
| `APPLE_ID` | Apple ID email |
| `APPLE_APP_SPECIFIC_PASSWORD` | Пароль приложения с appleid.apple.com |
| `APPLE_TEAM_ID` | Team ID |

Workflow подпишет app, создаст DMG и отправит на нотаризацию.

## Архитектура

CI на `macos-14` собирает **arm64** (Apple Silicon). Для Intel добавьте в `KeyFlip.xcconfig`:

```
ARCHS = arm64 x86_64
ONLY_ACTIVE_ARCH = NO
```

и проверьте сборку на обеих архитектурах.
