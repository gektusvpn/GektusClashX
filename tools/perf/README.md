# Контрольное профилирование 4.1

Контрольный коммит — 72ff50d594481ba828720cbc2dff14780cc6e766. Диагностика Go работает только в тестовом бинарнике Linux с тегом perf_diagnostics. APK для замеров использует контрольные JNI-библиотеки и отдельный ID com.gektus.clashx.debug.perf.

## Linux, Go и JSON

Из корня checkout выполните:

```bash
root="$PWD"
out="$root/build/perf"
mkdir -p "$out"
cd core
export GOWORK="$(GOWORK=off go run ./deppatches)"
cp "$(dirname "$GOWORK")/patch-manifest.txt" "$out/"
go test -tags=with_gvisor,perf_diagnostics -c -o "$out/core-perf.test" .
GEKTUS_PERF_OUTPUT="$out" "$out/core-perf.test" -test.run '^$' \
  -test.bench '^BenchmarkPerf' -test.benchmem -test.benchtime=300ms -test.count=3 \
  > "$out/bench.log"
GEKTUS_PERF_DURATION=5m "$out/core-perf.test" -test.run '^TestPerfLTE$' \
  -test.v -test.timeout=8m > "$out/lte.log"
GEKTUS_PERF_TRAFFIC=1 "$out/core-perf.test" -test.run '^TestPerfLoopback$' \
  -test.v -test.timeout=2m > "$out/traffic.log"
dart "$root/tools/perf/decode.dart" "$out"/proxies-*.json
```

Измените GEKTUS_PERF_DURATION на 15m, 30m или 60m и добавьте запас в
-test.timeout. Длинный прогон лучше выполнять отдельно от компиляции.
В нем идут локальные LTE health-check с ожидаемым HTTP 204 каждые 120 с,
timeout 2000 мс, lazy: false и интервалом загрузки 3600 с. Бенчмарк крупных
профилей использует 10–3000 синтетических узлов, Selector, URLTest, Fallback
и локальный rule-provider на 10 000 доменов. Mihomo отбрасывает пробельный
тестовый URL, поэтому замер JSON не запускает сетевые пробы. Замер Dart
включает только jsonDecode на VM хоста. Время Binder, JNI и построения
Flutter-моделей измеряйте отдельно.

Интенсивное профилирование запускайте отдельно:

```bash
"$out/core-perf.test" -test.run '^$' \
  -test.bench '^BenchmarkPerfProfile/mixed=true/proxies=3000/end-to-end-go$' \
  -test.benchtime=5s -test.cpuprofile="$out/proxy.cpu.pprof" \
  -test.memprofile="$out/proxy.mem.pprof" -test.mutexprofile="$out/proxy.mutex.pprof" \
  -test.blockprofile="$out/proxy.block.pprof"
go tool pprof -top "$out/core-perf.test" "$out/proxy.cpu.pprof"
go tool pprof -top -inuse_space "$out/core-perf.test" "$out/proxy.mem.pprof"
go tool pprof -top -alloc_space "$out/core-perf.test" "$out/proxy.mem.pprof"
```

In-use heap в pprof — срез удерживаемых объектов. Суммарные выделения
выражены в B/op или alloc_space. Для пика процесса используйте peak RSS
и динамику снимков. В обычных замерах диагностика сама не вызывает GC.
FD Linux включают дескриптор чтения каталога текущего процесса.

## Pixel 8 и Android TV

Используйте JNI из контрольной сборки. Gradle init script создаёт
изолированный debug APK с версией из pubspec.yaml и штатной debug-подписью.

```bash
(cd android && ./gradlew -I ../tools/perf/isolated-debug.init.gradle :app:assembleDebug)
# Сверьте ID com.gektus.clashx.debug.perf с помощью aapt dump badging.
adb install build/app/outputs/apk/debug/app-debug.apk
export GEKTUS_ANDROID_PACKAGE=com.gektus.clashx.debug.perf
tools/perf/android-sample.sh build/perf/android/off-dashboard 3 15
```

Сначала измерьте холодный старт, главное окно, список прокси, свёрнутое и
закрытое приложение без VPN. На выделенном устройстве повторите с тестовым
VPN и зафиксируйте 0/5/15/30/60 минут для разных состояний экрана и автономного
процесса. Каждой фазе назначьте свой каталог. Скрипт не запускает VPN и
читает только диагностические данные. GEKTUS_BATTERYSTATS=1 включает
дополнительные доступные показатели. Сопоставляйте CPU по дельтам utime
и stime из /proc/<pid>/stat, делённым на CLK_TCK и интервал. Окна dumpsys
cpuinfo могут быть старше текущей фазы. Суммируйте PSS по процессам на
каждом шаге. Если прошивка включает SwapPss в TOTAL PSS, показывайте также
размер резидентного PSS.

Для синтетических профилей запустите HTTP fixture и импортируйте URL
в изолированную копию. Для активного VPN подготовьте локальный TCP,
UDP и DNS трафик и фиксируйте фактически переданные байты.

```bash
python3 tools/perf/fixtures.py build/perf/fixtures --serve
adb reverse tcp:8877 tcp:8877
# http://127.0.0.1:8877/inline-1000.yaml
# http://127.0.0.1:8877/mixed-1000.yaml
# http://127.0.0.1:8877/lte.yaml
adb reverse --remove tcp:8877
```

Сравнивайте system, mixed, gVisor и mips на одном устройстве с одинаковыми
MTU 1500, IP-семейством, профилем, фазой прогрева и нагрузкой. Сравнивайте
debug с debug и release с release. Отдельный сеанс Android Studio
Profiler подходит для Java heap. Flutter/Dart heap можно анализировать
в профильном режиме через DevTools. Эти показатели не складываются с PSS.

Записывайте Perfetto отдельным сеансом. В Trace Processor/UI фильтруйте
Binder по PID обоих процессов и отличайте запросы, ответы, ACK и системные
транзакции. Для атрибуции к методу сопоставляйте события с кодами AIDL и
контролируемыми действиями. Храните системные трассы локально.

```bash
adb shell perfetto -o /data/misc/perfetto-traces/gektus-test.pftrace \
  -t 20s sched freq idle binder_driver
adb pull /data/misc/perfetto-traces/gektus-test.pftrace build/perf/
adb shell rm /data/misc/perfetto-traces/gektus-test.pftrace
```

Для энергии измеряйте несколько одинаковых интервалов без USB-зарядки.
Фиксируйте экран, сеть, сигнал, температуру, WakeLock и пробуждения.
Краткий замер CPU не позволяет оценить расход батареи.

## Порядок экспериментов

| Этап | Кандидат | Контроль регрессий |
|---|---|---|
| 4.2 | Компактное представление списка и однократное кодирование. Кэш карты тестировать отдельно. | Время, байты, аллокации, chunk/ACK на 10–3000 узлах. Порядок, описания, вложенность, fixed, Held picks, обновления providers. |
| 4.3 | Сокращение повторной передачи неизменившихся групп и соединений. | Binder-трассы, восстановление IPC, переключение профиля, фон и Android TV. |
| 4.4 | Измерение начальных и screen-on проб, Kotlin-проб и планировщика health-check. | LTE lazy=false, lazy, Held picks, смена сети и 60 минут автономной работы. |
| 4.5 | Повторный замер кучи после изменений IPC, сравнение TUN-стеков и оценка GC. | Сопоставимая нагрузка на Pixel и Android TV, пики CPU, память, latency и быстрый старт. |

## Сравнение getProxies на этапе 4.2

Соберите тестовые бинарники контрольной и проверяемой версии с одним
toolchain и одинаковыми тегами. Для каждого checkout подготовьте собственный
Go workspace. При сравнении повторной нагрузки используйте один и тот же
proxy_perf_linux_test.go. Запускайте пары последовательно, чередуя варианты
в каждом из трёх прогонов и сохраняя сырые логи.

```bash
GEKTUS_PERF_OUTPUT="$out" "$out/core-perf.test" -test.run '^$' \
  -test.bench '^BenchmarkPerfProfile' -test.benchmem -test.benchtime=180ms
GEKTUS_PROXY_REQUESTS=100 "$out/core-perf.test" -test.run '^TestPerfRepeatedProxyResponses$' -test.v
GEKTUS_PROXY_REQUESTS=1000 "$out/core-perf.test" -test.run '^TestPerfRepeatedProxyResponses$' -test.v
GEKTUS_PROXY_REQUESTS=100 GEKTUS_PROXY_PROFILE=lte \
  "$out/core-perf.test" -test.run '^TestPerfRepeatedProxyResponses$' -test.v
```

Для Linux-серий сравнивайте дельты alloc_B_total, GC cycles и CPU между
before и after. Снимок settled делается через 5 с без дополнительного GC.
Для оценки времени блокировки используйте фазу assemble с одним вызывающим:
она включает захват и освобождение runLock и сборку снимка. Отдельная фаза
encode-envelope использует готовый снимок. В ответе getProxies JSON передаётся
через AIDL как части с ACK. Число частей, рассчитанное по размеру JSON, не
является замером Binder-транзакций на устройстве.

## Условный getProxies на этапе 4.3

Пересоберите тестовый бинарник описанной выше командой. В каждом из трёх
запусков сравните baseline (старый GetProxies), full, unchanged и стоимость
SHA-256 на одних данных. Для устройства используйте только изолированный APK.

```bash
GEKTUS_PERF_OUTPUT="$out" "$out/core-perf.test" -test.run '^$' \
  -test.bench '^(BenchmarkPerfConditionalProxyIPC|BenchmarkPerfConnectionsIPC)' \
  -test.benchmem -test.benchtime=160ms
"$out/core-perf.test" -test.run '^TestPerfProxySnapshotStability$' -test.v
GEKTUS_PROXY_IPC_COUNT=1000 GEKTUS_PROXY_IPC_LEGACY=1 \
  "$out/core-perf.test" -test.run '^TestPerfConditionalProxySeries$' -test.v
GEKTUS_PROXY_IPC_COUNT=1000 GEKTUS_PROXY_IPC_LEGACY=0 \
  "$out/core-perf.test" -test.run '^TestPerfConditionalProxySeries$' -test.v
```

Повторите серии с 100 запросами. Фаза before/after включает первый полный
ответ. Для сравнения Dart decode передайте JSON-файлы трёх вариантов в
decode.dart. Размер и число частей рассчитываются по JSON, без заголовков
Parcel и накладных расходов IPC; время из этих тестов относится к Linux.

## Фоновые измерения на этапе 4.4

Для контрольной серии используйте коммит a77d3071872c3039c5c143a9852418a6137df422.
Go-тесты используют только локальный HTTP-сервер и входят только в тестовую
сборку Linux с тегом perf_diagnostics. Стенд считает реальные запросы к fixture.
Изменение флагов Go в этих тестах имитирует события экрана и UI.

```bash
cd core
export GOWORK="$(GOWORK=off go run ./deppatches)"
go test -race -tags=with_gvisor,perf_diagnostics -v -count=3 -run '^TestPerfBackground' .
go test -tags=with_gvisor,perf_diagnostics -c -o "$out/core-perf.test" .
GEKTUS_PERF_DURATION=5m "$out/core-perf.test" -test.run '^TestPerfLTE$' \
  -test.v -test.timeout=8m > "$out/lte-5m.log"
```

Для серии 15, 30, 60 или 65 минут замените длительность и оставьте запас в
test.timeout. Прогон 65 минут охватывает штатное обновление provider с интервалом
3600 секунд. Сопоставляйте сетевые пробы с журналом загрузок. В конце тест
отдельно выполняет ручное обновление. Для CPU берите дельту process_cpu_s между
idle-start и idle-end. Живая куча runtime/metrics относится к последнему GC.

На Pixel или Android TV используйте изолированный APK
com.gektus.clashx.debug.perf. Для первоначального измерения откройте его без VPN,
снимите отдельные серии для открытого и свёрнутого интерфейса. Для активных
сценариев нужно выделенное устройство или явное разрешение владельца на замену
VPN текущего пользователя. В изолированное приложение импортируйте
http://127.0.0.1:8877/lte.yaml с локального HTTP-сервера и adb reverse из
инструкции выше. Это fixture с двумя узлами, интервалами 120 и 3600 с и
ожидаемым 204. Для теста Kotlin-пробы задайте локальный generate_204 также
как URL проверки в самой диагностической копии. Разрешите системный запрос VPN
на тестовом устройстве и запустите подключение обычной кнопкой в приложении.
Отладчик Dart для этого не нужен.

```bash
export GEKTUS_ANDROID_PACKAGE=com.gektus.clashx.debug.perf
GEKTUS_BATTERYSTATS=1 tools/perf/android-background.sh build/perf/awake-ui 5 30
# Оставьте VPN активным и вручную выключите экран в выделенном окружении.
tools/perf/android-background.sh build/perf/screen-off-lock 3 5
GEKTUS_BATTERYSTATS=1 tools/perf/android-background.sh build/perf/screen-off-idle 30 60
# Повторите для 15/60/65 минут, возвращения UI и автономного запуска.
```

Запускайте серию WakeLock сразу перед сменой состояния экрана и фиксируйте
время перехода по часам устройства. В power.txt учитывайте активный тег
GektusClashX:vpn-tunnel в разделе Wake Locks и сверяйте владельца с UID
тестовой копии. При шаге 5 секунд момент освобождения ограничен соседними
замерами. Частый опрос ADB сам влияет на сон устройства. Для строгого замера
Doze и энергии используйте отдельную серию с редкими снимками или пассивной
трассировкой, фиксируйте подключение зарядки и условия радиосвязи.

Для автономной фазы запускайте ранее подтверждённый тестовый профиль через
плитку с закрытым Flutter и убедитесь по списку PID, что остался только
:remote. Отдельно проверяйте Always-on, смену сети и естественный выход из
idle на выделенном устройстве. Для сетевого эксперимента отметьте время смены
сети, появление DNS и первый успешный запрос. HTTP fixture через adb reverse
проверяет работу планировщика. Для измерения восстановления пользовательского
трафика нужен доступный через тестируемую сеть TCP/UDP/DNS-сервер, а не loopback.
Сопоставляйте Binder и JNI отдельно. Снимок dumpsys сам по себе не считает
обращения по методам или JNI callbacks. На Android TV фиксируйте отдельно
состояния дисплея, интерактивности и режима ожидания.

## Память и GC на этапе 4.5

Матрица запускается в отдельных Linux-процессах. Production-настройки
устанавливаются в initClash. Тест сначала подтверждает исходные off/70
через runtime/metrics, затем устанавливает параметры эксперимента и
проверяет их перед каждым снимком. Во всех вариантах сохранены штатные
принудительные GC на имеющихся путях применения конфигурации.

```bash
root="$PWD"
out="$root/build/perf-memory"
mkdir -p "$out"
(
  cd core
  export GOWORK="$(GOWORK=off go run ./deppatches)"
  go test -tags=with_gvisor,perf_diagnostics -c -o "$out/core-memory.test" .
)
GOMAXPROCS=4 tools/perf/gc-matrix.sh "$out/core-memory.test" "$out" screen
GOMAXPROCS=4 tools/perf/gc-matrix.sh "$out/core-memory.test" "$out" paired
python3 tools/perf/gc-summary.py "$out" screen > "$out/screen-summary.tsv"
python3 tools/perf/gc-summary.py "$out" paired > "$out/paired-summary.tsv"
GOMAXPROCS=4 tools/perf/gc-matrix.sh "$out/core-memory.test" "$out" profiles
GEKTUS_MEMORY_LIFECYCLE=1 GEKTUS_MEMORY_PROFILE_PREFIX="$out/retention" \
  "$out/core-memory.test" -test.run '^TestPerfMemoryResourceLifecycle$' -test.v
```

Первый проход покрывает все семь политик и пять профилей. Парный проход
чередует порядок baseline/A/E/B и выполняет по три повтора для small, MRS
и GEO. В каждом парном прогоне делаются 400 запросов снимка, 10 применений
профиля и фиксированная серия TCP/UDP/DNS. В нагрузке четыре клиента,
всего 32 TCP-соединения, 8192 обмена TCP и UDP и 512 DNS-запросов.
При сравнении закрепляйте бинарники за одинаковыми ядрами и записывайте
GOMAXPROCS. Go heap и GOMEMLIMIT не учитывают всю память процесса.
В логах go_limited_B означает Sys за вычетом HeapReleased. Для пика RSS
в сводке берётся максимум rusage и прочитанных снимков RSS.

GEO-heavy использует пять реально совпадающих GEOSITE-категорий по
70 000 записей и 32 768 GEOIP-записей. MRS-heavy добавляет два доменных
набора по 100 000 записей. Парный большой GEO-профиль включает те же MRS
и дополнительно проверяет lookup в небольшой ASN MMDB. Фикстуры
генерируются отдельно, чтобы их построение не вошло в метрики.
Измерения loopback проходят через внутренние пути Mihomo и DNS resolver.

Обычные контрольные серии не вызывают дополнительный GC. Режим profiles
сохраняет CPU и heap profiles отдельно. Фазы after-explicit-gc используются
только для изучения достижимости объектов. В тесте восстановления сравните
goroutine profiles по обе стороны от 30-секундного idle timeout HTTP.
В Linux учтите временные FD тестового HTTP-сервера; на Android Mihomo
отключает keep-alive у загрузки ресурсов.

Для контрольного LTE без ускорения интервалов запускайте отдельные процессы.

```bash
for limit in 70 96; do
  GEKTUS_MEMORY_GOGC=-1 GEKTUS_MEMORY_LIMIT_MIB="$limit" GEKTUS_PERF_DURATION=5m \
    "$out/core-memory.test" -test.run '^TestPerfLTE$' -test.v -test.timeout=7m \
    > "$out/lte-5m-$limit.log"
done
```

### Android и Android TV

Из чистой локальной копии с JNI и заголовками контрольной версии запустите
Flutter pub get и соберите arm64 profile отдельным Gradle init script.
В локальной копии достаточно записать пути к SDK и версию из pubspec.yaml
в android/local.properties. Подготовьте Flutter profile engine для целевого
ABI. Его Maven-артефакты отличаются от debug и release.
Секреты production signing в локальную копию не переносите.

```bash
flutter pub get
(cd android && ./gradlew -I ../tools/perf/isolated-profile.init.gradle \
  -Ptarget-platform=android-arm64 :app:assembleProfile)
```

Для 32-битного TV используйте android-arm и соответствующий Flutter engine.
Проверяйте, что у выбранного ABI есть libapp.so, libflutter.so и libclash.so.
Контрольный APK имеет ID com.gektus.clashx.profile.perf. Сверьте метаданные,
подпись и Go Build ID перед установкой. Для будущего Android A/B используйте
одинаковые Flutter profile, ABI, диагностический код, fixtures и тестовое
устройство. Сборка с Linux-тегом perf_diagnostics существует как Go-тест.
Она не добавляет Android IPC или постоянный сбор runtime-метрик в APK.

Для release запускайте `flutter build apk --release` из чистой копии.
Flutter в этом режиме генерирует registrant без dev-плагинов. Прямой
Gradle release после profile и Flutter release с `--no-pub` могут взять
существующий Java registrant со ссылкой на IntegrationTestPlugin, хотя
в release classpath плагина уже нет.

На выделенном устройстве подтвердите свободное место в /data и системное
разрешение VPN. Для Android TV дополнительно сохраните API, ABI, ядро,
MemTotal/MemAvailable, SwapTotal/SwapFree, ZRAM если данные доступны, состояние
экрана и режим питания. Затем подайте одинаковый локальный поток видео
или контролируемый TCP, UDP и DNS. Используйте выделенный тестовый профиль.
Снимайте PSS и SwapPss по PID Flutter и :remote отдельно. Во время серии
зафиксируйте объём данных, число обменов, ошибки, потерю пакетов и задержки.

Для TUN выберите в тестовом профиле по очереди system, mixed, gvisor и mips
с MTU 1500 и фиксированными GC, DNS, маршрутами и congestion controller.
Сначала прогоните IPv4, затем IPv6 и dual stack, если сеть это поддерживает.
Повторите с закрытым интерфейсом и с выключенным экраном. Проверьте
длительные соединения, восстановление после изменения сети и 65 минут для
часового обновления LTE. Linux loopback-замеры не характеризуют эти стеки.

## Упаковка Android на этапе 4.6

Готовьте JNI всех трёх ABI одним набором Go, NDK и патчей. Используйте
чистую копию исходников, одинаковые `--dart-define`, `--build-name` и
`--build-number` для сопоставимых артефактов. В рабочем релизном процессе
Flutter сам пересоздаёт Java registrant для release. Сборка release с
`--no-pub` после debug/profile может оставить ссылку на integration_test.

```bash
flutter build apk --release
# Сохраните app-release.apk отдельно перед следующей сборкой.
ORG_GRADLE_PROJECT_gektusStandaloneAbiVersion=true \
  flutter build apk --release --split-per-abi
flutter build appbundle --release
```

Флаг задаёт сплитам прямой раздачи тот же versionCode, что и универсальному
APK с теми же аргументами видимой версии. У штатного Flutter есть ABI
смещения +1000/+2000/+4000, которые могут блокировать смену варианта через
установку универсального APK. Флаг применяется только к release split APK.
Для обновления приложения дополнительно нужны одинаковые applicationId
и сертификат. Сравнивайте versionCode и сертификат реальных артефактов
перед распространением. AAB сохраняет отдельный сценарий сборки.

Для прямой загрузки сохраняйте GektusClashX-android-universal.apk и
предлагайте GektusClashX-android-{arm64-v8a,armeabi-v7a,x86_64}.apk как
отдельные варианты. Уточняйте ABI Android, например через getprop
ro.product.cpu.abilist. AAB подходит для генерации оптимальных пакетов
магазином или bundletool. Встроенный обновлятор продолжает выбирать
универсальное имя.

```bash
python3 tools/perf/apk-inspect.py --release path/to/release.apk
"$ANDROID_SDK_ROOT/build-tools/36.0.0/zipalign" -c -P 16 4 path/to/release.apk
"$ANDROID_SDK_ROOT/build-tools/36.0.0/apksigner" verify --verbose path/to/release.apk
"$ANDROID_SDK_ROOT/build-tools/36.0.0/aapt" dump badging path/to/release.apk
```

Отчёт разделяет сжатое содержимое, заголовки ZIP, локальные extra fields,
промежутки без записей, центральный каталог и APK Signing Block. Для ELF
сохраняются параметры PT_LOAD каждой библиотеки. Сжатые нативные файлы
извлекаются при установке. Для 16 КиБ проверяйте ELF отдельно от zipalign.
Установочный размер, Go heap и PSS измеряйте независимо от размера APK.
Собирайте локальные тестовые артефакты с отдельным applicationId и
тестовым ключом. Храните production signing в существующем процессе.
