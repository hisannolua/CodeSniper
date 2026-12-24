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

### Как снайпер принимает анонсы (механизм референса)

Исходный файл `HISANNO_Code_Sniper_Reference.lua.txt` — рабочий снайпер, и его
приём анонсов сохранён в сборке **как есть**, без самодельных замен:

1. **GUI-лейблы** (`watchLabel`): скан PlayerGui + DescendantAdded +
   Text-changed. В этой игре сюда попадает баннер `AdminAnnounceGui`.
   Блоклист референса (`rolled`, `1 in`, `sold`, `invalid`, ...) отсекает
   роллы и прочий шум ещё до матчёрa.
2. **TextChatService** (`MessageReceived`): SYSTEM-сообщения идут в матчёр,
   PLAYER — только в лог и не триггерят.
3. **SetCore-хук** (`hookfunction` на `StarterGui.SetCore`):
   `SendNotification` / `ChatMakeSystemMessage`.
4. **`hookNet`** (адаптация под эту игру): ремоуты `RE_Announcement` /
   `RE_ServerNotify` / `RE_NotificationService/Notify` хукются по точным именам
   (retry 20×0.5с, пока не появится Net) + скан остальных RemoteEvent в Net по
   source обработчика (`AnnouncementController` / `NotificationController` /
   `GlobalPlayerAnnounceClient`) и по анонс-имени. Именно через
   `RE_Announcement` в этой игре идут код-анонсы, поэтому этот канал — основной;
   каналы 1–3 работают параллельно как резерв.

Диагностика Finder'а показала, что игровой анонс идёт через `RE_Announcement`
и `RE_ServerNotify` в `Packages.Net` (GUI — `AdminAnnounceGui`) — именно
поэтому старый поиск по `NotificationController` ремоут не находил.

Дополнительно на входе (`logMessage` и `handleExternalAnnouncement`) стоит
узкий фильтр роллов: `rolled` + (`brainrot` | `1 in` | `rolled a/an`) → текст
молча выбрасывается. Ролл-анонсы вида `player rolled (brainrot) 1 in?` не
попадут ни в консоль, ни в шаги кода ни с какого канала; одиночное слово-шаг
`ROLLED` фильтр не трогает.

GUI-гейт в `logMessage` обобщён: раньше лейбл принимался только если начинался
с `USE CODE:`/`USECODE:`, а триггер-онли анонс (`OG LAST CODE USE:` без слов в
том же сообщении) сразу выходил без `awaitingAnswer` — теперь любой совпавший
триггер с GUI-источника ставит ожидание слов, и многокомпонентные дропы
собираются полностью.

Приём через `RE_Announcement` сделан робастным к формату пэйлоада: текст
извлекается из известных ключей (`Text/Message/Content/Body/Description/
Announcement` и lowercase-вариантов), иначе берётся самая длинная строка
таблицы (включая вложенную); при `(title, text)` обрабатывается самая длинная
строка; источник всегда нормализуется в `SYSTEM` (ремоуты серверные). В
`logMessage`/`watchLabel` срезаются префиксы `[SYSTEM]`, `System:`, `Admin:`
и т.п. перед матчёром. `hookNet`: retry Net 60×0.5с, при неудаче флаг хука
сбрасывается — повторное включение снайпера повторяет попытку.

Автоотправка кода: если собранные слова не добирают до счётчика меню
(«Submit after msgs»), код отправляется после 1.5с без новых слов — таймер
сбрасывается каждым новым словом. Код одним сообщением больше не ждёт вечно.

Античит игры: все анонсы обфусцированы — кириллические буквы-омоглифы вместо
латинских и zero-width символы между буквами. Пэйлоад `RE_Announcement`:
`(текст, число, "Blop", nil, nil, {Admin, UserId, Hacker})`. Вход каждого
канала проходит `normalizeAnnounceText`: срезает zero-width символы и маппит
омоглифы в латиницу; триггер `MORE CODE` / `MORE CODES` добавлен в список;
аргумент `"Blop"` игнорируется (иначе забивал шаги).

Формат пэйлоада хендлера `AnnouncementController` по-прежнему не зафиксирован
(строка или таблица) — он нужен только чтобы TEST показывал настоящий баннер
игры. Тест по-прежнему **фаерит** `RE_Announcement` двумя формами на каждое
сообщение (строка + таблица без Title; лишние аргументы раньше принимались
за шаги) и слушает свой же фаер листенером, поэтому в логе снова видны
`Step:`/`Attempting:`. Приём реальных кодов от дампа не зависит — он работает
хуком на `RE_Announcement` + каналами референса. Если захочешь идеальный TEST-баннер, пришли вывод
`tools/dump_announce_handler.lua` (**v3**: полный дамп по анонсам — Net-ремоуты,
GUI-деревья, контроллеры, getinfo/getconstants/getupvalues хендлеров + live-захват:
аргументы ремоутов, system-чат, лейблы, SetCore; консоль сворачивается кнопкой
`[-]`, перетаскивается за заголовок, кнопка **DOWNLOAD** сохраняет дамп в
`workspace/HISANNO_announce_dump.txt` (фолбэк — буфер обмена), **COPY** — в буфер,
**FIRE TEST** — проверка форм пэйлоада на лету) — формат будет повторён точь-в-точь.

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
