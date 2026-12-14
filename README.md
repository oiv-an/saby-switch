# Saby Switch

Один выключатель для всего «подписного» софта на macOS: **Saby (СБИС)**, **Saby Center**, **КриптоПро ЭЦП Browser plug-in**, **Госплагин** и **Рутокен Плагин**.

Для кого: вы на Маке, Saby нужен раз в месяц — подписать акт или выставить счёт, — а всё остальное время не хочется, чтобы в системе висели фоновые службы, автозапуски, мосты браузера и полностью доверенный корневой сертификат.

**Включить** → поработали с документами → **Выключить**. Без пароля при каждом нажатии.

> Неофициальный проект, не связан с ООО «Тензор», КриптоПро, Минцифры и разработчиками Госплагина/Рутокена. Используйте на свой риск.

## Что делает «Выключить»

1. Останавливает процессы: Saby, Saby Center, NmhTransport, Госплагин, КриптоПро `nmcades`, Рутокен `IFCPlugin`.
2. Отключает и выгружает службы launchd: `ru.sbis.sabycenter_service`, `ru.saby.sabycenter_checker` (системные), `ru.sbis.sbis3plugin_autorun`, `ru.iitrust.guagent` (пользовательские). Ничего не запустится само ни сейчас, ни после перезагрузки.
3. Убирает «мосты» браузера (native messaging manifests) Saby, Госплагина, КриптоПро и Рутокена из Chrome/Chromium/Яндекс/Edge/Firefox в `/Library/Application Support/saby-switch/nmh-parked/`. Без них сайт не может запустить подписные программы.
4. **Снимает доверие macOS к `Russian Trusted Root CA`** (если оно было включено). Сам сертификат остаётся в связке ключей — снимается только отметка «доверять». Перед этим проверяется SHA-1 сертификата `8FF915CC AB7BC16F 8C5C8099 D53E0E11 5B3AEC2F`.

«Включить» возвращает всё обратно и запускает Saby. Доверие к сертификату возвращается, только если его снял сам Saby Switch.

### Почему сертификат

При «Установке сертификатов УЦ» в Saby корневой сертификат Минцифры помечается в macOS как **полностью доверенный для всего**. Это значит, что Safari, Chrome и любые программы примут сертификат любого сайта, выпущенный этим центром. Для подписи документов нужна только цепочка в хранилищах КриптоПро — её Saby Switch не трогает. Доверие macOS нужно лишь на время работы с Saby, поэтому оно включается и выключается вместе с ним.

## Установка

Нужны macOS и установленный Saby (`/Applications/Saby.app`).

```bash
git clone https://github.com/<owner>/saby-switch.git
cd saby-switch
./install.sh
```

Пароль администратора спросится **один раз**. Появится приложение `~/Applications/Saby Switch.app` (ищется через Spotlight / Launchpad).

Из терминала:

```bash
/usr/local/libexec/saby-switch/saby-switch on     # включить
/usr/local/libexec/saby-switch/saby-switch off    # выключить
/usr/local/libexec/saby-switch/saby-switch state  # состояние
```

Обновление: `git pull && ./install.sh`.

## Удаление

```bash
./uninstall.sh
```

Сначала возвращает всё, что было убрано (мосты браузера, службы Saby Center, доверие к сертификату), потом удаляет скрипты, правило sudo и приложение. Сам Saby не трогается.

## Как устроено и что с безопасностью

- `install.sh` копирует скрипты в `/usr/local/libexec/saby-switch/` (владелец root, обычный пользователь их не изменит) и создаёт `/etc/sudoers.d/saby-switch`: текущему пользователю разрешено **без пароля запускать только два скрипта** — `saby-on-root.sh` и `saby-off-root.sh` — **без аргументов**.
- Установщик проверяет, что `/usr`, `/usr/local`, `/usr/local/libexec` принадлежат root и недоступны на запись другим, иначе отказывается ставиться (защита от подмены каталога).
- **Честный риск:** любая программа, запущенная под вашим пользователем, тоже сможет включить или выключить подписной софт и доверие к сертификату. Ничего другого это правило не даёт. Если вам это не подходит — не ставьте или удалите (`./uninstall.sh`).
- Сертификаты, ключи, контейнеры КриптоПро, Рутокен и разрешения macOS (TCC) не трогаются. Приложения не удаляются.

## Ограничения

- Проверено на macOS 26 (Apple Silicon), Saby 26.5, КриптоПро CSP 5.0.
- Пути и имена служб зашиты в `libexec/lib.sh`. Если Saby после обновления поменяет их — поправьте там и перезапустите `./install.sh`. PR приветствуются.
- Firefox per-user манифесты (`~/Library/Application Support/Mozilla/...`) не обрабатываются — только системные.
- При снятии/возврате доверия macOS иногда показывает окно подтверждения — подтвердите.

---

## English

**Saby Switch** is a one-click on/off switch for the Russian e-signature stack on macOS (Saby/SBIS, Saby Center, CryptoPro browser plug-in, Gosplugin, Rutoken plug-in). *Off* stops all processes, disables their launchd jobs, parks the browser native-messaging manifests and removes macOS admin trust for `Russian Trusted Root CA` (the certificate stays in the keychain). *On* restores everything and launches Saby.

Install with `./install.sh` (admin password once; installs root-owned scripts to `/usr/local/libexec/saby-switch/`, a sudoers rule allowing only the two on/off scripts without a password, and `~/Applications/Saby Switch.app`). Remove with `./uninstall.sh`. Unofficial, use at your own risk.

## License

MIT — see [LICENSE](LICENSE).
