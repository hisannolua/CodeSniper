# CodeSniper — HISANNO Code Sniper

Один standalone-файл **`HISANNO_Code_Sniper.lua`** (Roblox executor / Luau):

- **Меню** — целиком из `Ace_code_sniper_updated_2.txt`, бренд **ACE → HISANNO**
  (заголовок «HISANNO CODE SNIPER», имя GUI `HISANNOCodeSniperUI`, конфиг
  `hisanno_code_sniper_config.json`, футер «HISANNO») + одна карточка
  **Self-test** (окно стало выше на 36px).
- **Функция** — из `HISANNO_Code_Sniper_Reference.lua.txt`, но **без всего UI**:
  HUD-пилюля со статусом и карточка настроек Code Sniper вырезаны,
  статус теперь пишется в консоль меню.

## Что делает ядро (HISANNO)

1. Слушает объявления: `TextChatService.MessageReceived` (system/global/admin…;
   сообщения игроков только логируются, сабмит по ним не делается), лейблы в
   PlayerGui/CoreGui-чате (только явный `USE CODE:`), `StarterGui.SetCore`
   нотификации и `Packages.Net` RemoteEvent от `NotificationController`.
2. Строгий матч триггера в **начале** сообщения → очистка ответа → решение
   математики (`12+30`, `7 times 6` → `42`) → сбор из N слов → сабмит.
3. Сабмит: `PlayerGui.Codes.Codes.CodeRedeem` (TextBox + Confirm), при отсутствии —
   универсальный поиск из Ace (`typeAndSubmitCode`) как fallback.
4. Фичи из меню Ace сохранены: **AI riddle solver** (для вопросов-загадок без
   триггера), **Retype invalid** (перепечатать отклонённый код).

## Управление (меню)

| Контрол | Что значит |
|---|---|
| Верхний правый тоггл | Мастер-вкл/выкл снайпера (`setCodes`) |
| Auto submit | Сабмитить сразу; выкл — только заполнить бокс и лог |
| Riddle solver | AI-решение загадок-вопросов |
| Submit after msgs | Сколько слов собрать до сабмита (`wordLimit`, 1–10, синкается с ядром) |
| Retype invalid | Перепечатать код при ответе invalid/expired |
| **Self-test → TEST** | Фейковый анонс в игровом формате — проверка работоспособности (см. ниже) |

## Self-test (проверка работоспособности)

Кнопка **TEST** шлёт **только фейковые игровые анонсы** через настоящий
`NotificationController` RemoteEvent игры из `Packages.Net` (firesignal,
fallback — `getconnections` + `c:Fire`). Никакого своего GUI/баннеров:
игра показывает анонс своей родной GUI, а хук снайпера получает событие
ровно как серверный анонс.

Последовательность — как настоящий дроп:

1. Первое сообщение — триггер: `USE CODE:`
2. Дальше каждое слово — отдельным сообщением (количество слов =
   `Submit after msgs`, по умолчанию 3 → всего 4 сообщения)

**Слова каждый запуск случайные и разные** (4–7 случайных букв, без повторов
внутри запуска) — тест пишет их в лог до отправки, чтобы было видно, какой
код сейчас соберётся ядром. Если игровой ремоут не нашёлся — тест честно
пишет в лог `not found` и ничего не шлёт.

Что смотреть в логе: `Trigger found!` → `Step: … (n/N)` → `Attempting: "…"` →
`Success:` / реакция игры в боксе Codes. Если Auto submit выкл — код только
заполнится в бокс без сабмита (тест так и подскажет в логе).
Тест не стартует, пока идёт сбор настоящего кода или сабмит, и требует
включённого снайпера (верхний тоггл).

### Реальные анонс-ремоуты этой игры (найдены по дампу)

Диагностика (`tools/find_announcement_gui.lua`, только читает структуру)
показала: игровой анонс идёт через **`RE_Announcement`** и **`RE_ServerNotify`**
в `Packages.Net` (обработчик — `AnnouncementController`, GUI — `AdminAnnounceGui`),
плюс `RE_NotificationService/Notify`. Именно поэтому старый поиск по
`NotificationController` не находил ремоут. Теперь `hookNet` хукает эти три
ремоута по точным именам (работает и без getconnections) + скан по
контроллеру `AnnouncementController`/`GlobalPlayerAnnounceClient` для других
игр, а self-test фаерит сначала `RE_Announcement`: игра показывает настоящий
баннер `AdminAnnounceGui`, снайпер получает событие как серверное.

Формат пэйлоада хендлера `AnnouncementController` неизвестен (строка или таблица),
поэтому тест фаерит ремоут **двумя формами** на каждое сообщение — строкой и
таблицей `{Text, Message, Duration, Sender...}` (без поля Title: лишние
аргументы хук снайпера мог принять за шаги кода). Наш хук дедупит одинаковые
тексты в пределах секунды, так что шаги не задваиваются. Если баннер игры так
и не появился — запусти `tools/dump_announce_handler.lua`: он дампит
constants/upvalues хендлера, дерево `AdminAnnounceGui` **и в live-режиме
записывает следующий настоящий анонс** (аргументы ремоутов, system-чат,
изменения лейбла `AdminAnnounceGui`). Пришли вывод — формат будет повторён
точь-в-точь.

Если в другой игре тест снова напишет `not found` — запусти диагностику и
пришли скрин её окна:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/hisannolua/CodeSniper/arena/07785cce-codesniper/tools/find_announcement_gui.lua"))()
```

## Триггеры: 604 → 2480 (только по теме CODE)

База — оригинальные 604 из референса. Добавлены **только похожие CODE-фразы**
в том же стиле анонсов игры (без новых существительных типа puzzle/hint и
без форм `your …` — убрано):

- тиры **OG / CELESTIAL / OMEGA** (+ `THE OG …`) × позиции **FIRST / LAST / FINAL**:
  `OG USE CODE:`, `CELESTIAL FIRST CODE:`, `OMEGA LAST CODE:`,
  `LAST OG CODE USE:`, `FINAL CELESTIAL CODE USE:` и т.п. — все порядки слов
  (`use code`, `code use`, `usecode`) с разделителями `:`, `is:`, `;`, `=`, `...`, `!`;
- та же тир/позиция тема для riddle/math (в оригинале тир-блоки для них уже были);
- явные опечатки **USSE CODE: / USEE CODE:** (+ `USSEE`, `UUSE`, с тирами и позициями)
  — дополнительно к автогенерации удвоенных букв.

Механика сохранена: автогенерация вариантов с удвоенными/утроенными буквами и
collapsed-матч. Матчер по-прежнему матчит только с начала строки, бакеты по
первой букве держат скорость (300 матчей — ~0.2s в тесте, сборка фраз ~0.1s).

## Delay: уменьшены

| Место | Было | Стало |
|---|---|---|
| Fast redeem | 0.01s | 0.01s |
| Normal redeem | 0.1s | **0.02s** |
| После сабмита (очистка бокса) | 0.1s | **0.02s** |
| Ace fallback: запись в бокс / клик | 0.05s | **0.01s** (fast) |
| Ace fallback: открытие UI кнопками | 0.2s | **0.05s** |
| Ace fallback: опрос бокса | 0.1s | **0.03s** |

Spam Submit (20 активаций Confirm) и Fast Redeem живут теперь в конфиге
(без UI, как просили): ключи `spamSubmit`, `fastRedeem`, `logAll` в
`hisanno_code_sniper_config.json` (дефолты в начале скрипта). Старый
`ace_code_..._config.json` подхватывается один раз для миграции.
Дублирование одного кода теперь спадает через 30 секунд (было — навсегда).

## Сборка

```bash
python3 tools/build_hisanno.py   # пересобирает HISANNO_Code_Sniper.lua из google_drive/
```

Остановка из консоли исполнителя: `getgenv().StopHISANNO()` (алиас `StopAura`).
