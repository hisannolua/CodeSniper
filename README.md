# CodeSniper — HISANNO Code Sniper

Один standalone-файл **`HISANNO_Code_Sniper.lua`** (Roblox executor / Luau):

- **Меню** — целиком из `Ace_code_sniper_updated_2.txt`, бренд **ACE → HISANNO**
  (заголовок «HISANNO CODE SNIPER», имя GUI `HISANNOCodeSniperUI`, конфиг
  `hisanno_code_sniper_config.json`, футер «HISANNO»).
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

## Триггеры: 604 → 1740

Добавлены похожие фразы вокруг тех же существительных + новые `scramble`,
`scrambled`, `puzzle`, `hint`:

- формы: `X is`, `X is:`, `X:`, `X;`, `X =`, `X-`, `X...`, `X!`, `use X`,
  `use the X`, `your X is`, `final/last/new/next/todays X is`,
  `the X of today is`, `X drop`, `X to use`, `solve X`, `solve the X`…
- префиксы `og` / `celestial` / `omega` (+ `the og …`) для
  code/riddle/math/anagram/scramble/puzzle/answer/password/secret code/code word.

Существующая механика сохранена: автогенерация вариантов с удвоенными/утроенными
буквами (`cooode`, `ussee`) и collapsed-матч. Добавлена оптимизация по первой
букве (бакеты) — матчер по-прежнему матчит только с начала строки, но с 1740
триггерами не лагает.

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
