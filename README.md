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

Кнопка **TEST** вызывает тест **через реальный канал анонсов игры**, а не
напрямую в консоль/обработчик:

1. **Основной канал** — тест фаерит настоящий `NotificationController`
   RemoteEvent из `Packages.Net` (через `firesignal`, fallback —
   `getconnections` + `c:Fire`). Игра показывает по нему свою родную
   анонс-GUI, а хук снайпера получает событие ровно как серверный анонс.
   Шаги как в реальном дропе: `USE CODE:` → по одному слову фейкового кода
   отдельными анонсами (количество слов = `Submit after msgs`, код
   уникальный каждый раз: `HISANNO####`, `TEST`, `PART3`…). Параллельно
   сверху экрана висит баннер анонса с нарастающим текстом.
2. **Fallback** (ремоут не нашёлся / нет firesignal) — создаётся реальный
   on-screen GUI-лейбл в PlayerGui с полным текстом `USE CODE: …`, его
   подхватывает вотчер лейблов ядра (`watchLabel` → `logMessage`).

Что смотреть в логе: `Trigger found!` → `Step: … (n/N)` → `Attempting: "…"` →
`Success:` / реакция игры в боксе Codes. Если Auto submit выкл — код только
заполнится в бокс без сабмита (тест так и подскажет в логе).
Тест не стартует, пока идёт сбор настоящего кода или сабмит, и требует
включённого снайпера (верхний тоггл).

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
