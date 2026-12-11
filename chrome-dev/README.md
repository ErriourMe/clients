# ErriourWarden для Chrome

Расширение использует интерфейс Bitwarden и подключается к установленному ErriourWarden
через Chrome Native Messaging. Вход, разблокировка и ключи остаются в настольном
клиенте. Импорт и экспорт открываются в настольном приложении.

## Установка на Linux

Для сборки из исходников, из корня репозитория:

```bash
./patches/build-linux.sh ../erriourwarden-build
./chrome-dev/dev.sh prepare ../erriourwarden-build
./chrome-dev/install.sh ../erriourwarden-build/apps/desktop/dist/linux-unpacked
```

Команда `install.sh` устанавливает ErriourWarden в меню приложений и сохраняет
привязку для текущей папки `chrome-dev`. Если совместимая сборка уже лежит
в соседней папке `erriourwarden-chrome-dev/desktop-linked`, путь можно опустить.

1. В `chrome://extensions` включи **Режим разработчика** и нажми **Загрузить
   распакованное расширение**. Выбери папку `chrome-dev`.
2. Выйди из старой версии ErriourWarden, включая значок в трее, если она ещё открыта.
3. Открой **ErriourWarden** из меню приложений и разблокируй хранилище.

При обычном запуске ErriourWarden сам регистрирует соединение для установленных
Chrome, Helium и Chromium. При блокировке приложения расширение закрывает доступ
к хранилищу. Ключ подключения хранится в локальном `connection.js` и файле
`erriourwarden-chrome.json` в профиле настольного клиента. Если переместить
папку `chrome-dev`, запусти установку повторно, чтобы обновить привязку.

После пересборки расширения нажми **Перезагрузить** на его карточке
в `chrome://extensions`.
