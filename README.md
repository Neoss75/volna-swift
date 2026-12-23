<p align="center">
  <img src="docs/icon.png" width="128" alt="Волна">
</p>

<h1 align="center">Волна</h1>

<p align="center">
  Музыкальный плеер для iPhone: ваши файлы без потерь и интернет-радио.<br>
  <i>A music player for iPhone: your own lossless files and internet radio.</i>
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6838443443"><img src="https://img.shields.io/badge/App%20Store-Волна%20плеер-0D96F6?logo=appstore&logoColor=white" alt="App Store"></a>
  <a href="https://testflight.apple.com/join/PwKdBktx"><img src="https://img.shields.io/badge/TestFlight-открытый%20тест-6E6E73?logo=apple&logoColor=white" alt="TestFlight"></a>
  <img src="https://img.shields.io/badge/CarPlay-да-34C759?logo=apple&logoColor=white" alt="CarPlay">
  <img src="https://img.shields.io/badge/iOS-26%2B-black?logo=apple" alt="iOS 26+">
  <img src="https://img.shields.io/badge/SwiftUI-AVAudioEngine-F05138?logo=swift&logoColor=white" alt="SwiftUI">
  <a href="https://github.com/Neoss75/volna-swift/actions/workflows/check.yml"><img src="https://github.com/Neoss75/volna-swift/actions/workflows/check.yml/badge.svg" alt="Проверка"></a>
</p>

<p align="center">
  <img src="docs/player.png" width="200" alt="Плеер">
  <img src="docs/list.png" width="200" alt="Список песен">
  <img src="docs/radio.png" width="200" alt="Радио">
  <img src="docs/eq.png" width="200" alt="Эквалайзер">
</p>

## Установка

**[Скачать в App Store](https://apps.apple.com/app/id6838443443)**, бесплатно, без рекламы и регистрации. Нужен iPhone с iOS 26 или новее.

Новые версии сначала выходят в открытом бета-тесте: **[присоединиться через TestFlight](https://testflight.apple.com/join/PwKdBktx)**.

## Возможности

**Музыка**
- FLAC, ALAC, MP3, AAC, WAV, AIFF, OGG (Vorbis), Opus, WavPack, APE (Monkey's Audio), Musepack и TTA, CUE-листы для альбомов одним файлом.
- Файлы и папки прямо из «Файлов» и iCloud Drive: ничего не копируется. Новые песни в добавленной папке появляются сами.
- Передача с компьютера по Wi-Fi: перетащите файлы в браузер.
- Альбомы, исполнители с фото из Deezer, папки, избранное, плейлисты и подборки, которые собираются сами: «Утро», «Вечер», «Давно не слушали».
- Плейлисты с компьютера и из других плееров: .m3u, .m3u8, .pls, .wpl, .xspf.
- Редактор тегов: название, исполнитель, альбом, номер, жанр и обложка из «Фото». Файл не меняется.
- Значок у песни показывает, где она лежит: на iPhone, в iCloud, пришла по Wi-Fi или на внешнем диске.
- Нажатие на название включает песню, нажатие на обложку включает её и открывает плеер.

**Воспроизведение**
- Переход без пауз, кроссфейд до 12 секунд, пропуск тишины в начале и в конце песни.
- Очередь: песню, альбом, исполнителя или плейлист — следующими или в конец; очередь можно сохранить как плейлист.
- Повтор отрезка A–B, скорость от 0,5× до 2×, тональность отдельно от скорости.
- Таймер сна на время или к нужному часу.
- Будильник: звонит началом выбранной песни, «Слушать» включает музыку или радиостанцию, которая становится громче понемногу.
- Кнопки «Песни» и «Радио» внизу переключают звук: «Радио» включает последнюю станцию, «Песни» продолжают песню с того же места.
- По желанию плеер сразу при запуске продолжает то, что играло до закрытия.

**Радио**
- Кнопка «Распознать песню» (значок Shazam) у радио: если станция не передаёт название, Shazam узнаёт песню за 12 секунд, дальше находятся обложка и текст. Распознанные песни собираются в список (значок Shazam вверху панели радио).
- «Что только что играло?» — в меню по долгому нажатию на значок Shazam: песня уже закончилась, а Волна всё равно её узнает — по названиям от станции или через Shazam по последним полутора минутам эфира, которые держатся в памяти (на диск ничего не пишется).
- Кнопка «Shazam на радио» для Пункта управления и экрана блокировки: распознаёт песню, не открывая плеер.
- Каталог по странам и жанрам, станции добавляются группой с флагом и логотипами.
- Сортировка станций (как добавлены, по алфавиту, чаще слушаю) и свои группы: станцию можно перенести в другую группу, группу — переименовать или свернуть.
- Логотип для станции без картинки находится сам: в каталоге Radio Browser или на сайте станции.
- Запись эфира: каждая песня — отдельным файлом с названием, записи сами попадают в библиотеку. Кнопка записи рядом с Shazam, её можно убрать. Запись, удалённая через «Файлы», уходит и из списка, а удалённая в плеере — освобождает место на iPhone.
- Карточка песни в эфире с названием станции — кнопкой «Поделиться».
- Свои списки .m3u и .pls или ссылка на поток. MP3, AAC и HLS.
- Название и обложка песни, которая играет на станции, текст — по кнопке «Найти в интернете». Проверка, какие станции отвечают.

**Звук**
- Эквалайзер на 10 полос и точный эквалайзер до 20 фильтров.
- Эквалайзер по жанру: настройка подбирается по жанру из тегов песни, по желанию.
- Профили для 6000 с лишним моделей наушников из AutoEq.
- Бас и высокие, ширина стерео, реверберация с пресетами помещений.
- Выравнивание громкости: своё измерение или теги ReplayGain (по песне или по альбому). DR у песни и альбома показывает, насколько живой звук.
- Кроссфид для наушников: каналы немного смешиваются, как у колонок.
- Hi-Res на внешнем ЦАП, прямой вывод без обработки.
- «Путь звука» показывает по шагам, что происходит со звуком от файла до наушников, включая скорость, тональность и моно.

**CarPlay**
- Песни, альбомы, исполнители, плейлисты и радио на экране машины.
- Нажатие включает песню или станцию и открывает экран «Сейчас играет».

**Внешний вид и управление**
- Тёмная и светлая темы, 6 цветов, «стекло интерфейса»: ползунок прозрачности панелей и карточек с размытой обложкой за ними. Кнопки обычные, стеклянные, матовые или хромированные, с настройкой прозрачности.
- 22 визуализации и заставка на весь экран. Тексты песен с подсветкой строки и переводом на телефоне. Карточка песни с обложкой и строкой из текста — для сторис и мессенджеров (кнопка рядом с сердечком).
- Нижнее меню настраивается: лишние кнопки можно убрать.
- Виджет, Пункт управления (в том числе кнопка «Радио» — последняя станция), экран блокировки и Dynamic Island (таймер сна и запись эфира), Siri и «Команды».
- «Итоги года» в статистике: часы музыки, песни, исполнитель, месяц и станция года — картинкой для сторис.
- ListenBrainz: история прослушиваний на listenbrainz.org, по желанию.
- Справка в настройках: что умеет Волна и где это найти. «О приложении» перечисляет всё, что уходит в интернет. Оценить плеер в App Store — Настройки → О приложении.
- Шесть языков: русский, украинский, английский, польский, немецкий и французский.

**Приватность.** Файлы, статистика и плейлисты остаются на телефоне. В интернет уходят только исполнитель, альбом и название песни, если включён поиск обложек и текстов (для своих файлов или для песен на радио), имена исполнителей для их фото, запросы к станциям и каталогу радио, поиск логотипов для станций без картинки и, только когда вы сами просите распознать песню (значок Shazam, «Что только что играло?» или кнопка в Пункте управления), цифровой отпечаток звука радио в Shazam (Apple). Если вы подключили ListenBrainz, туда уходят исполнитель, название, альбом и длительность прослушанных песен.

## English

Volna plays your own music files and internet radio on iPhone.
- **Formats:** FLAC, ALAC, MP3, AAC, WAV, AIFF, OGG, Opus, WavPack, APE, Musepack and TTA, plus CUE sheets. Playlists from a computer: .m3u, .m3u8, .pls, .wpl, .xspf.
- **Library:** files stay where they are in the Files app and iCloud Drive.
- **Radio:** a catalog by country and genre, Shazam with “What was just playing?” (the last minute and a half kept in memory) and a Control Centre / Lock Screen button, recording into a file per song, share cards, your own .m3u and .pls lists, logos found for stations without one.
- **Sound:** a 10-band and a parametric equaliser (optionally following the song's genre), AutoEq profiles for 6,000+ headphones, treble, stereo width and reverb, loudness levelling with ReplayGain tags, Hi-Res output to external DACs and bit-perfect direct output.
- **CarPlay:** songs, albums, artists, playlists and radio on the car's screen.
- **More:** Songs and Radio buttons that switch the sound, optional play at launch, a year in review picture for stories, a tag and cover editor, a queue for whole albums and playlists, gapless playback, crossfade, A–B repeat, lyrics, 22 visualisations, a glass button style, an alarm and a sleep timer.
- **Languages:** English, Polish, German, French, Ukrainian and Russian.
- **How to get it:** [App Store](https://apps.apple.com/app/id6838443443) (free, no ads, no account), iOS 26 or later. New versions come first to the [public TestFlight beta](https://testflight.apple.com/join/PwKdBktx).

## Отзывы и поддержка

Пишите на **volna_player@siteprofree.email** или в [Issues](https://github.com/Neoss75/volna-swift/issues).
Ошибки также можно присылать прямо из TestFlight: снимок экрана → «Отправить отзыв».

## Для разработчиков

- Swift и SwiftUI, звук через AVAudioEngine. Проект Xcode описан в `project.yml` (XcodeGen), `.xcodeproj` в репозитории нет.
- Сборка идёт на GitHub Actions, Mac не нужен:
  - `check.yml` собирает плеер для симулятора, запускает самопроверку и тесты касаний и снимает экраны;
  - `testflight.yml` подписывает плеер и отправляет его в TestFlight, а заодно сохраняет неподписанный `.ipa` на 14 дней.
- Bundle id `com.neoss75.volna.swift`, iOS 26+, только iPhone.
- Тексты лежат в `Shared/Translations.swift` строками `ru‖uk‖en‖pl‖de‖fr`, их полноту проверяет `scripts/check-texts.py`.
- Все текстовые файлы с переносами строк LF, это проверяется при сборке.

| Папка | Что внутри |
|---|---|
| `Sources/Volna/` | воспроизведение, библиотека, радио, звук, будильник, CarPlay |
| `Sources/Volna/Views/` | экраны и настройки |
| `Sources/Vorbis/` | декодер OGG Vorbis (stb_vorbis) |
| `Sources/Codecs/` | декодеры WavPack, Monkey's Audio и Musepack (BSD) и общий вход к ним |
| `Widget/` | виджет и кнопки Пункта управления |
| `Shared/` | тексты на шести языках |
| `UITests/` | тесты касаний и жестов |
| `scripts/` | снимки экрана в симуляторе, проверка текстов |

## Благодарности

- [AutoEq](https://github.com/jaakkopasanen/AutoEq): профили наушников (`Resources/AutoEq-LICENSE.txt`).
- [Radio Browser](https://www.radio-browser.info) и [radio-playlists](https://github.com/AlonDrilich/radio-playlists): каталог станций (CC0).
- [stb_vorbis](https://github.com/nothings/stb): декодер OGG Vorbis (public domain).
- [WavPack](https://github.com/dbry/WavPack) 5.9.0, [Monkey's Audio](https://monkeysaudio.com) SDK 13.51, [Musepack](https://www.musepack.net) r475: декодеры, лицензия BSD (`Resources/*-LICENSE.txt`).
- [Deezer](https://www.deezer.com): фото исполнителей.
- [lrclib.net](https://lrclib.net): тексты песен.
