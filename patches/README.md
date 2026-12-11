# ErriourWarden

Ветка `main` содержит исходники Bitwarden, отключение Azure-воркфлоу и эту папку. Изменения приложения ErriourWarden хранятся в пронумерованных патчах. Скрипты применяют их по порядку в отдельном Git worktree. При конфликте сборка останавливается и сохраняет состояние `git am` для исправления.

## Сборка для Linux

Из корня форка выполните команду. Укажите новую папку для сборки. Версии Node.js и Rust берутся из `.nvmrc` и `apps/desktop/desktop_native/rust-toolchain.toml` выбранной базы.

```sh
./patches/build-linux.sh ../erriourwarden-build
```

Готовый клиент появится в `../erriourwarden-build/apps/desktop/dist/linux-unpacked/` на x64. Для другого базового коммита передайте вторым аргументом ссылку Git. Например, чтобы проверить свежий upstream, выполните команды ниже. Удалённый репозиторий `upstream` достаточно добавить один раз.

```sh
git remote add upstream https://github.com/bitwarden/clients.git
git fetch upstream main
./patches/build-linux.sh ../erriourwarden-next upstream/main
```

Чтобы только наложить патчи, используйте `./patches/apply.sh <новая-папка> [база]`.

## Обновление патчей

Правьте исходники в worktree с наложенными патчами. Закоммитьте изменения там и добавьте очередной патч из коммита. Например, для одного нового коммита:

```sh
git -C ../erriourwarden-build format-patch -1 --start-number 4 --no-signature -o "$(pwd)/patches"
```

Для следующего патча укажите номер, следующий за последним в папке. Проверьте применение серии в новом worktree и закоммитьте файлы в `patches/` в форке.

При обновлении базы сохраните отключение Azure-воркфлоу в `main` форка. Наложите серию на новый `upstream/main` в отдельном worktree. Разрешите конфликты в worktree и продолжите с помощью `git am --continue`. Когда вся серия применится, выгрузите её заново через `git format-patch` от нового базового коммита и замените предыдущую серию. После этого проверьте сборку.
