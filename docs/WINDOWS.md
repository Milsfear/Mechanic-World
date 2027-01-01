# MECHANIC WORLD для Windows x64

[Запустить игру](../exports/MechanicWorld.exe) · [Управление и первые шаги](../README.md) · [Рецепты и цены](PROGRESSION.md)

## Как запустить

Для запуска исходников откройте project.godot в Godot 4.8 и нажмите F5. Папка exports исключена из Git. Инструкция ниже относится к отдельно полученной сборке Windows.

1. Откройте папку `exports` и дважды щёлкните `MechanicWorld.exe`. Для переноса на другой компьютер скопируйте этот файл. Внутри находятся сцены, модели, иконки и звук. Интернет, редактор Godot и отдельный PCK для запуска не нужны.
2. Дождитесь окончания высадки. Нажмите E у дома, откройте сундук, затем выберите «Верстак». Если продолжаете старую игру, нажмите F9 до первого сохранения.
3. Для сохранения нажмите F6 или выберите «Сохранить игру» в настройках. В Windows введите в адресной строке проводника `%APPDATA%\Godot\app_userdata\MECHANIC WORLD`. Основной файл — `island.mws`, предыдущая запись — `island.mws.bak`. В текущей версии исходников F9 показывает до пяти записей. При переносе прогресса закройте игру и скопируйте все имеющиеся файлы island.mws, island.mws.bak, island.mws.2, island.mws.3 и island.mws.4.

## Что проверено

| Проверка | Результат |
| --- | --- |
| Экспорт | Godot Engine v4.8.stable.official.6b1d9928d, профиль `Windows Desktop`, Release |
| Формат | Windows PE x86-64, встроенный PCK, один EXE |
| Размер | 106 466 904 байт (101,53 МиБ), dev fa5b1a9 |
| Проверка запуска | Из распакованного ZIP, 300 кадров с фиксированным шагом 1/60 с. Загрузилась главная сцена, выход с кодом 0. |
| Графика | OpenGL 3.3, Compatibility, Intel UHD Graphics |
| Логика в Godot | `home_progress`, `supply`, `workshop_update`, `trade` прошли без ошибок |

Повторный экспорт завершён без ошибок. После распаковки ZIP контрольная сумма EXE совпала с исходной.

[Контрольная сумма SHA-256](../exports/MechanicWorld.exe.sha256)

```text
91D7E3926ED9C172D383A98C8FEC2B91D761D4F98CA506952D59900F7B71B543
```

Проверить копию можно в PowerShell из папки с игрой.

```powershell
Get-FileHash .\MechanicWorld.exe -Algorithm SHA256
```

## Как повторить сборку из исходников

В корне проекта должны быть `project.godot`, `export_presets.cfg` и папка `exports`. Шаблон Windows x64 той же версии движка положите в `build/windows_release_x86_64.exe`. Для исключения временных файлов из импорта используйте `build/.gdignore`. В командах ниже `godot` обозначает консольный файл Godot в PATH.

```powershell
godot --headless --import
godot --headless --log-file ./build/release_check.log --export-release "Windows Desktop" exports/MechanicWorld.exe
```

После экспорта проверьте код завершения и журнал. Для контрольного запуска из папки `exports` используйте следующую команду. При обычной игре запускайте файл без параметров.

```powershell
.\MechanicWorld.exe --log-file "$PWD\..\build\release_run.log" --fixed-fps 60 --quit-after 300 --verbose
```

Профиль исключает из пакета тесты, документацию и папки сборки. После изменений кода пересоберите EXE и обновите размер и контрольную сумму в этом документе. Журнал прошлых сборок хранится в [DEVELOPMENT.md](DEVELOPMENT.md).

## Если игра не открывается на другом ПК

Распакуйте exports/MechanicWorld-Windows.zip и запустите Start-OpenGL.cmd рядом с EXE. Он выбирает OpenGL 3.3 и показывает код выхода. Журнал находится в %TEMP%\MechanicWorld-OpenGL.log. Если окно игры не появилось, сохраните текст из консоли и сообщение Windows.

