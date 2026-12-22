/// One text per line: Russian ‖ Ukrainian ‖ English. {} is replaced by a value, what follows # only tells equal words apart.
/// scripts/check-texts.py makes sure that nothing is missing.
enum Translations {
    static let text = #"""
файл не найден: его переместили или удалили в «Файлах»‖файл не знайдено: його перемістили або видалили у «Файлах»‖file not found: it was moved or deleted in Files
У всех песен уже есть обложки‖Усі пісні вже мають обкладинки‖All songs already have covers
Ищу обложки: ‖Шукаю обкладинки: ‖Looking for covers:
песня‖пісня‖song
песни‖пісні‖songs
песен‖пісень‖songs
Добавлено: ‖Додано: ‖Added:
уже в списке: {}‖вже у списку: {}‖already in the list: {}
не удалось: {}‖не вдалося: {}‖failed: {}
Папок пока нет. Добавьте папку целиком‖Папок ще немає. Додайте папку цілком‖No folders yet. Add a whole folder
Новые песни в папках: {}‖Нові пісні в папках: {}‖New songs in folders: {}
Новых песен в папках нет‖Нових пісень у папках немає‖No new songs in folders
Сохранено‖Збережено‖Saved
Файл не открывается‖Файл не відкривається‖The file cannot be opened
Возвращено из файла‖Повернуто з файлу‖Restored from the file
Удалено: «{}»‖Видалено: «{}»‖Removed: “{}”
Удалено ‖Видалено ‖Removed
Отменить‖Скасувати‖Undo
Возвращено‖Повернуто‖Restored
Убрано из избранного‖Прибрано з обраного‖Removed from favourites
Добавлено в избранное‖Додано в обране‖Added to favourites
Плейлист создан. Добавляйте песни через «⋯»‖Плейлист створено. Додавайте пісні через «⋯»‖Playlist created. Add songs with “⋯”
Добавлено в «{}»‖Додано в «{}»‖Added to “{}”
Уже есть в «{}»‖Вже є в «{}»‖Already in “{}”
Убрано из плейлиста‖Прибрано з плейлиста‖Removed from the playlist
Плейлист удалён, песни остались‖Плейлист видалено, пісні залишилися‖Playlist deleted, the songs stay
Обложка убрана‖Обкладинку прибрано‖Cover removed
Сыграет следующей‖Зіграє наступною‖Will play next
Добавлено в очередь‖Додано в чергу‖Added to the queue
Перемешивание включено‖Перемішування увімкнено‖Shuffle on
Перемешивание выключено‖Перемішування вимкнено‖Shuffle off
Повтор: ‖Повтор: ‖Repeat:
выключен‖вимкнено‖off
вся очередь‖вся черга‖whole queue
один трек‖один трек‖one song
Сначала добавьте музыку: «Песни» → «+»‖Спочатку додайте музику: «Пісні» → «+»‖Add some music first: Songs → “+”
Не удалось включить звук: {}‖Не вдалося увімкнути звук: {}‖Could not start the sound: {}
Это начало списка‖Це початок списку‖This is the start of the list
не удалось открыть файл‖не вдалося відкрити файл‖could not open the file
Таймер сна: воспроизведение остановлено‖Таймер сну: відтворення зупинено‖Sleep timer: playback stopped
Столбики‖Стовпчики‖Bars
Пики‖Піки‖Peaks
Зеркало‖Дзеркало‖Mirror
Индикатор‖Індикатор‖LED meter
Точки‖Крапки‖Dots
Спектр‖Спектр‖Spectrum
Ленты‖Стрічки‖Ribbons
Осциллограф‖Осцилограф‖Oscilloscope
Стереофигура‖Стереофігура‖Stereo figure
Горы‖Гори‖Mountains
Потоки‖Потоки‖Streams
Калейдоскоп‖Калейдоскоп‖Kaleidoscope
Мозаика‖Мозаїка‖Mosaic
Капля‖Крапля‖Drop
Сияние‖Сяйво‖Aurora
Конфетти‖Конфеті‖Confetti
Искры‖Іскри‖Sparks
Пульс‖Пульс‖Pulse
Звёзды‖Зірки‖Stars
Лепестки‖Пелюстки‖Petals
Круг‖Коло‖Ring
Стрелки L/R‖Стрілки L/R‖VU meters L/R
Выключено‖Вимкнено‖Off
Цвета: ‖Кольори: ‖Colours: 
Визуализация: ‖Візуалізація: ‖Visualisation:
Статистика сброшена‖Статистику скинуто‖Statistics reset
Пока ничего не прослушано. Статистика копится сама, пока играет музыка.‖Поки нічого не прослухано. Статистика накопичується сама, поки грає музика.‖Nothing played yet. Statistics collect by themselves while music plays.
Всего {} · {} · сегодня {}‖Усього {} · {} · сьогодні {}‖Total {} · {} · today {}
прослушивание‖прослуховування‖play
прослушивания‖прослуховування‖plays
прослушиваний‖прослуховувань‖plays
Неизвестный исполнитель‖Невідомий виконавець‖Unknown artist
 дБ‖ дБ‖ dB
{} ч {} мин‖{} год {} хв‖{} h {} min
{} мин‖{} хв‖{} min
{} с‖{} с‖{} s
%.1f МБ‖%.1f МБ‖%.1f MB
{} кбит/с‖{} кбіт/с‖{} kbps
VBR ≈ {} кбит/с‖VBR ≈ {} кбіт/с‖VBR ≈ {} kbps
≈ {} кбит/с‖≈ {} кбіт/с‖≈ {} kbps
 кбит/с‖ кбіт/с‖ kbps
%g кГц‖%g кГц‖%g kHz
{} бит / {}‖{} біт / {}‖{} bit / {}
В тон плеера‖У тон плеєра‖Player accent
По уровню‖За рівнем‖By level
Радуга‖Веселка‖Rainbow
Огонь‖Вогонь‖Fire
Неон‖Неон‖Neon
Раздел‖Розділ‖Section
Поиск по названию, артисту…‖Пошук за назвою, артистом…‖Search titles, artists…
Очистить поиск‖Очистити пошук‖Clear search
Все‖Усі‖All
♥ Избранное‖♥ Обране‖♥ Favourites
Без потерь‖Без втрат‖Lossless
Недавние‖Недавні‖Recent
Часто играют‖Часто грають‖Most played
Давно не слушали‖Давно не слухали‖Not played lately
+ Плейлист‖+ Плейлист‖+ Playlist
Сортировка‖Сортування‖Sort
По добавлению‖За додаванням‖By date added
По названию‖За назвою‖By title
По исполнителю‖За виконавцем‖By artist
Разные исполнители‖Різні виконавці‖Various artists
Без альбома‖Без альбому‖No album
Папок пока нет. Добавьте папку целиком, и новые песни из неё будут появляться сами.‖Папок ще немає. Додайте папку цілком, і нові пісні з неї з’являтимуться самі.‖No folders yet. Add a whole folder, and new songs from it will appear by themselves.
Список пуст. Добавьте файлы или папку.‖Список порожній. Додайте файли або папку.‖The list is empty. Add files or a folder.
Файлы‖Файли‖Files
Папку‖Папку‖Folder
альбом‖альбом‖album
альбома‖альбоми‖albums
альбомов‖альбомів‖albums
Папка‖Папка‖Folder
Играть‖Грати‖Play
Перемешать‖Перемішати‖Shuffle
Показано {} из {}‖Показано {} з {}‖Showing {} of {}
Переименовать‖Перейменувати‖Rename
Удалить‖Видалити‖Delete
Удалить все‖Видалити всі‖Remove all
Удалить ({})‖Видалити ({})‖Remove ({})
Убрать из плеера: {}? Файлы останутся на месте, а записи радио и песни, присланные по Wi-Fi, удалятся.‖Прибрати з плеєра: {}? Файли залишаться на місці, а записи радіо й пісні, надіслані по Wi-Fi, видаляться.‖Remove from the player: {}? The files stay where they are, but radio recordings and songs sent over Wi-Fi are deleted.
Убрать из плеера‖Прибрати з плеєра‖Remove from the player
Удалить плейлист «{}»? Песни останутся.‖Видалити плейлист «{}»? Пісні залишаться.‖Delete the playlist “{}”? The songs stay.
Удалить плейлист‖Видалити плейлист‖Delete playlist
Ничего не найдено‖Нічого не знайдено‖Nothing found
В избранном пока пусто. Нажмите ♥ у песни, чтобы добавить её сюда.‖В обраному поки порожньо. Натисніть ♥ біля пісні, щоб додати її сюди.‖No favourites yet. Tap ♥ next to a song to add it here.
Плейлист пуст. Добавьте песни через «⋯» → «Добавить в плейлист».‖Плейлист порожній. Додайте пісні через «⋯» → «Додати в плейлист».‖The playlist is empty. Add songs with “⋯” → “Add to playlist”.
Песен без потерь пока нет. Это файлы FLAC, ALAC, WAV, AIFF, WavPack, APE и TTA.‖Пісень без втрат поки немає. Це файли FLAC, ALAC, WAV, AIFF, WavPack, APE і TTA.‖No lossless songs yet. These are FLAC, ALAC, WAV, AIFF, WavPack, APE and TTA files.
Здесь появятся песни, которые вы слушаете чаще всего.‖Тут з’являться пісні, які ви слухаєте найчастіше.‖The songs you play most will appear here.
Название‖Назва‖Title
Исполнитель‖Виконавець‖Artist
Альбом‖Альбом‖Album
Меняется только в плеере, сам файл «{}» остаётся как есть.‖Змінюється лише в плеєрі, сам файл «{}» залишається як є.‖Changes only in the player, the file “{}” stays as it is.
Поменять местами название и исполнителя‖Поміняти місцями назву та виконавця‖Swap title and artist
Вернуть из файла‖Повернути з файлу‖Restore from the file
Изменить‖Змінити‖Edit
Отмена‖Скасувати‖Cancel
Сохранить‖Зберегти‖Save
текст песни‖текст пісні‖lyrics
Найти в интернете‖Знайти в інтернеті‖Find online
Вставить текст‖Вставити текст‖Paste lyrics
Изменить текст‖Змінити текст‖Edit lyrics
Удалить текст‖Видалити текст‖Delete lyrics
Действия с текстом‖Дії з текстом‖Lyrics actions
Закрыть текст‖Закрити текст‖Close lyrics
Сначала выберите песню.‖Спочатку виберіть пісню.‖Choose a song first.
Ищу текст на lrclib.net…‖Шукаю текст на lrclib.net…‖Looking on lrclib.net…
Текста для этой песни пока нет.‖Тексту для цієї пісні поки немає.‖No lyrics for this song yet.
Поиск отправит название, исполнителя и длительность песни на сайт lrclib.net. Ещё можно добавить вместе с песней файл .lrc с тем же именем.‖Пошук надішле назву, виконавця й тривалість пісні на сайт lrclib.net. Ще можна додати разом із піснею файл .lrc з тим самим ім’ям.‖The search sends the title, artist and length of the song to lrclib.net. You can also add a .lrc file with the same name together with the song.
Найден текст с синхронизацией‖Знайдено текст із синхронізацією‖Synced lyrics found
Найден текст‖Знайдено текст‖Lyrics found
Текст не найден. Его можно вставить вручную‖Текст не знайдено. Його можна вставити вручну‖No lyrics found. You can paste them by hand
Не удалось связаться с lrclib.net. Проверьте интернет‖Не вдалося зв’язатися з lrclib.net. Перевірте інтернет‖Could not reach lrclib.net. Check the internet connection
Текст удалён‖Текст видалено‖Lyrics deleted
Вставьте текст. Строки вида [01:23.45] будут подсвечиваться в такт песне.‖Вставте текст. Рядки на кшталт [01:23.45] підсвічуватимуться в такт пісні.‖Paste the lyrics. Lines like [01:23.45] light up in time with the song.
Текст песни‖Текст пісні‖Lyrics
Добавить папку‖Додати папку‖Add folder
Добавить файлы‖Додати файли‖Add files
Закрыть‖Закрити‖Close
Список песен‖Список пісень‖Song list
Очередь‖Черга‖Queue
Эквалайзер‖Еквалайзер‖Equaliser
Настройки‖Налаштування‖Settings
Статистика‖Статистика‖Statistics
Играть следующей‖Грати наступною‖Play next
В конец очереди‖У кінець черги‖Add to queue
Убрать из избранного‖Прибрати з обраного‖Remove from favourites
В избранное‖В обране‖Add to favourites
Добавить в плейлист‖Додати в плейлист‖Add to playlist
Новый плейлист‖Новий плейлист‖New playlist
Убрать из «{}»‖Прибрати з «{}»‖Remove from “{}”
Найти другую обложку‖Знайти іншу обкладинку‖Find another cover
Найти обложку в интернете‖Знайти обкладинку в інтернеті‖Find a cover online
Убрать найденную обложку‖Прибрати знайдену обкладинку‖Remove the found cover
Изменить название…‖Змінити назву…‖Edit title…
Удалить из плеера‖Видалити з плеєра‖Remove from the player
файл не открывается‖файл не відкривається‖the file cannot be opened
без потерь‖без втрат‖lossless
передана по Wi-Fi‖передана по Wi-Fi‖sent over Wi-Fi
в iCloud Drive‖в iCloud Drive‖in iCloud Drive
на внешнем диске‖на зовнішньому диску‖on an external drive
на iPhone‖на iPhone‖on iPhone
Действия с песней‖Дії з піснею‖Song actions
Очередь пуста. Откройте «Песни» и выберите трек.‖Черга порожня. Відкрийте «Пісні» та виберіть трек.‖The queue is empty. Open Songs and choose one.
Нажатие на песню в списке запускает весь список с этого места. Перетащите строку, чтобы поменять порядок; смахните, чтобы убрать.‖Натискання на пісню у списку запускає весь список із цього місця. Перетягніть рядок, щоб змінити порядок; змахніть, щоб прибрати.‖Tapping a song in a list plays the whole list from there. Drag a row to change the order, swipe to remove it.
Эквалайзер включён‖Еквалайзер увімкнено‖Equaliser on
Сбросить‖Скинути‖Reset
Свой‖Свій‖Custom
 герц‖ герц‖ hertz
Предусилитель‖Передпідсилювач‖Preamp
10 полос, ±12 дБ. Двойное нажатие на полосу сбрасывает её в ноль. Крайние полосы поднимают весь самый низ и весь верх, до 20 кГц.‖10 смуг, ±12 дБ. Подвійне натискання на смугу скидає її в нуль. Крайні смуги піднімають увесь найнижчий діапазон і весь верх, до 20 кГц.‖10 bands, ±12 dB. Double-tap a band to set it to zero. The outer bands lift all of the lowest bass and all of the top, up to 20 kHz.
всего прослушано‖усього прослухано‖played in total
разные песни‖різні пісні‖different songs
разных песен‖різних пісень‖different songs
сегодня‖сьогодні‖today
Последние 7 дней, минут в день‖Останні 7 днів, хвилин на день‖Last 7 days, minutes a day
Чаще всего‖Найчастіше‖Most played
раз‖раз‖time
раза‖рази‖times
раз#мн‖разів‖times
Исполнители‖Виконавці‖Artists
Пока пусто.‖Поки порожньо.‖Nothing here yet.
Сбросить статистику‖Скинути статистику‖Reset statistics
Сбросить всю статистику прослушиваний? Это нельзя отменить.‖Скинути всю статистику прослуховувань? Це не можна скасувати.‖Reset all listening statistics? This cannot be undone.
сег.‖сьог.‖today
Нажмите на столбик, чтобы увидеть точное значение.‖Натисніть на стовпчик, щоб побачити точне значення.‖Tap a bar to see the exact value.
Вс‖Нд‖Sun
Пн‖Пн‖Mon
Вт‖Вт‖Tue
Ср‖Ср‖Wed
Чт‖Чт‖Thu
Пт‖Пт‖Fri
Сб‖Сб‖Sat
Ищу обложку…‖Шукаю обкладинку…‖Looking for a cover…
Выберите обложку‖Виберіть обкладинку‖Choose a cover
Обложка не найдена‖Обкладинку не знайдено‖No cover found
iTunes просит подождать минуту, попробуйте позже‖iTunes просить зачекати хвилину, спробуйте пізніше‖iTunes asks to wait a minute, try again later
Не удалось связаться с iTunes. Проверьте интернет‖Не вдалося зв’язатися з iTunes. Перевірте інтернет‖Could not reach iTunes. Check the internet connection
Обложка сохранена‖Обкладинку збережено‖Cover saved
Не удалось скачать обложку‖Не вдалося завантажити обкладинку‖Could not download the cover
Читаю песни…‖Читаю пісні…‖Reading songs…
Волна‖Волна‖Volna
ПРЯМОЙ‖ПРЯМИЙ‖DIRECT
Файл без потерь‖Файл без втрат‖Lossless file
Прямой вывод‖Прямий вивід‖Direct output
Hi-Res: песня идёт без пересчёта частоты‖Hi-Res: пісня йде без перерахунку частоти‖Hi-Res: the song plays at its own sample rate
Режим Hi-Res включён, сейчас не используется‖Режим Hi-Res увімкнено, зараз не використовується‖Hi-Res mode is on, not in use now
Обложка. Смахивание переключает песню‖Обкладинка. Змахування перемикає пісню‖Cover. Swipe to change the song
Ничего не выбрано‖Нічого не вибрано‖Nothing chosen
Добавить в избранное‖Додати в обране‖Add to favourites
Откройте «Песни» и добавьте музыку‖Відкрийте «Пісні» та додайте музику‖Open Songs and add some music
Откройте «Песни» и выберите трек‖Відкрийте «Пісні» та виберіть трек‖Open Songs and choose one
{} из {}‖{} з {}‖{} of {}
выравн. ‖вирівн. ‖gain
Позиция в треке‖Позиція в треку‖Position in the song
Предыдущий‖Попередній‖Previous
Пауза‖Пауза‖Pause
Следующий‖Наступний‖Next
Повтор‖Повтор‖Repeat
Таймер сна: остановка после этого трека‖Таймер сну: зупинка після цього треку‖Sleep timer: stops after this song
Таймер сна: ‖Таймер сну: ‖Sleep timer:
Песни‖Пісні‖Songs
Громкость‖Гучність‖Volume
Скрыть громкость‖Сховати гучність‖Hide volume
Плейлист {}‖Плейлист {}‖Playlist {}
Переименовать плейлист‖Перейменувати плейлист‖Rename playlist
Заставка. Нажмите, чтобы вернуться к плееру‖Заставка. Натисніть, щоб повернутися до плеєра‖Screensaver. Tap to return to the player
Обработка звука‖Обробка звуку‖Sound processing
Выравнивание громкости‖Вирівнювання гучності‖Loudness levelling
Воспроизведение‖Відтворення‖Playback
Оформление‖Оформлення‖Appearance
Визуализация‖Візуалізація‖Visualisation
Библиотека и файлы‖Бібліотека та файли‖Library and files
Обложки‖Обкладинки‖Covers
Тексты песен‖Тексти пісень‖Lyrics
О приложении‖Про застосунок‖About
Выключен‖Вимкнено‖Off
бас +‖бас +‖bass +
лимитер включён‖лімітер увімкнено‖limiter on
лимитер выключен‖лімітер вимкнено‖limiter off
Включено‖Увімкнено‖On
кроссфейд {} с‖кросфейд {} с‖crossfade {} s
без пауз‖без пауз‖gapless
без кроссфейда‖без кросфейду‖no crossfade
таймер сна‖таймер сну‖sleep timer
Тёмная‖Темна‖Dark
Светлая‖Світла‖Light
Как в системе‖Як у системі‖Same as iPhone
плейлист‖плейлист‖playlist
плейлиста‖плейлисти‖playlists
плейлистов‖плейлистів‖playlists
Поиск в iTunes включён‖Пошук в iTunes увімкнено‖iTunes search on
Поиск выключен‖Пошук вимкнено‖Search off
Показан вместо обложки‖Показано замість обкладинки‖Shown instead of the cover
Открывается кнопкой на главном экране‖Відкривається кнопкою на головному екрані‖Opens with a button on the main screen
Пока ничего не прослушано‖Поки нічого не прослухано‖Nothing played yet
Всего ‖Усього ‖Total
Волна ‖Волна ‖Volna
центр‖центр‖centre
Л ‖Л ‖L
П ‖П ‖R
Тембр‖Тембр‖Tone
Усиление баса‖Підсилення басу‖Bass boost
Открыть эквалайзер‖Відкрити еквалайзер‖Open the equaliser
Стерео‖Стерео‖Stereo
Баланс‖Баланс‖Balance
Защита от искажений‖Захист від спотворень‖Distortion protection
Лимитер‖Лімітер‖Limiter
Убирает хрип, когда бас или эквалайзер сильно подняты.‖Прибирає хрип, коли бас або еквалайзер сильно підняті.‖Removes crackling when the bass or the equaliser is turned up a lot.
Сбросить обработку‖Скинути обробку‖Reset processing
Выравнивать громкость между песнями‖Вирівнювати гучність між піснями‖Level loudness between songs
Плеер один раз измеряет громкость каждой песни и подстраивает её, чтобы тихие и громкие треки звучали одинаково. Сами файлы не меняются.‖Плеєр один раз вимірює гучність кожної пісні та підлаштовує її, щоб тихі й гучні треки звучали однаково. Самі файли не змінюються.‖The player measures every song once and adjusts it, so that quiet and loud songs sound the same. The files do not change.
Измерения‖Вимірювання‖Measurements
Измерено {} из {}‖Виміряно {} з {}‖Measured {} of {}
 · идёт измерение…‖ · триває вимірювання…‖ · measuring…
Текущая песня: ‖Поточна пісня: ‖Current song:
Измерить всю библиотеку‖Виміряти всю бібліотеку‖Measure the whole library
Вся библиотека уже измерена‖Усю бібліотеку вже виміряно‖The whole library is already measured
Измеряю громкость: ‖Вимірюю гучність: ‖Measuring loudness:
Переход между песнями‖Перехід між піснями‖Between songs
Кроссфейд‖Кросфейд‖Crossfade
выкл‖вимк‖off
Конец песни плавно затухает, а следующая нарастает поверх него. Работает при автоматическом переходе. Кнопки «вперёд» и «назад» и свайп по обложке переключают сразу.‖Кінець пісні плавно згасає, а наступна наростає поверх нього. Працює під час автоматичного переходу. Кнопки «вперед» і «назад» та свайп по обкладинці перемикають одразу.‖The end of a song fades out while the next one fades in over it. Works when songs change by themselves. The next and previous buttons and a swipe on the cover switch at once.
Без пауз‖Без пауз‖Gapless
Песни без пауз между собой‖Пісні без пауз між собою‖No gaps between songs
Следующая песня начинается ровно в конце предыдущей: важно для концертов и альбомов, где музыка не прерывается. Работает, когда кроссфейд выключен и у обеих песен одинаковая частота и число каналов.‖Наступна пісня починається рівно в кінці попередньої: важливо для концертів та альбомів, де музика не переривається. Працює, коли кросфейд вимкнено і в обох пісень однакова частота та кількість каналів.‖The next song starts exactly where the last one ends: it matters for concerts and albums without breaks. Works when crossfade is off and both songs have the same sample rate and number of channels.
Скорость‖Швидкість‖Speed
Сохранять высоту тона‖Зберігати висоту тону‖Keep the pitch
Обычная скорость‖Звичайна швидкість‖Normal speed
Таймер сна‖Таймер сну‖Sleep timer
1 час‖1 година‖1 hour
{} минут‖{} хвилин‖{} minutes
Таймер сна: {} минут‖Таймер сну: {} хвилин‖Sleep timer: {} minutes
После трека‖Після треку‖After this song
Файл‖Файл‖File
{} бит / ‖{} біт / ‖{} bit /
Частота‖Частота‖Sample rate
Подстраивать вывод под файл‖Підлаштовувати вивід під файл‖Match the output to the file
Значок LOSSLESS на главном экране: файл без потерь (FLAC, ALAC, WAV, AIFF, WavPack, APE, TTA). Он говорит о файле, а не о наушниках.‖Значок LOSSLESS на головному екрані: файл без втрат (FLAC, ALAC, WAV, AIFF, WavPack, APE, TTA). Він говорить про файл, а не про навушники.‖The LOSSLESS mark on the main screen: a lossless file (FLAC, ALAC, WAV, AIFF, WavPack, APE, TTA). It is about the file, not the headphones.
Значок HI-RES на главном экране: контур означает, что режим включён, закрашенный — что песня выше качества CD и идёт на ЦАП без пересчёта.‖Значок HI-RES на головному екрані: контур означає, що режим увімкнено, зафарбований — що пісня вища за якість CD і йде на ЦАП без перерахунку.‖The HI-RES mark on the main screen: an outline means the mode is on, a filled one means the song is better than CD quality and reaches the DAC without resampling.
Работает с внешним ЦАП по USB-C или HDMI: он переключается на частоту песни, и она идёт без пересчёта. Динамик и Bluetooth работают на своей частоте, её поменять нельзя, а Bluetooth к тому же сжимает звук.‖Працює із зовнішнім ЦАП через USB-C або HDMI: він перемикається на частоту пісні, і вона йде без перерахунку. Динамік і Bluetooth працюють на своїй частоті, її змінити не можна, а Bluetooth до того ж стискає звук.‖Works with an external DAC over USB-C or HDMI: it switches to the sample rate of the song, so nothing is resampled. The speaker and Bluetooth have a fixed rate, and Bluetooth compresses the sound as well.
Обработка‖Обробка‖Processing
Выключает всё, что меняет звук: эквалайзер, профиль наушников, всю обработку, выравнивание громкости, скорость и тональность. Ваши настройки сохраняются и вернутся, когда вы выключите этот режим.‖Вимикає все, що змінює звук: еквалайзер, профіль навушників, усю обробку, вирівнювання гучності, швидкість і тональність. Ваші налаштування зберігаються й повернуться, коли ви вимкнете цей режим.‖Turns off everything that changes the sound: the equaliser, the headphone profile, all processing, volume levelling, speed and pitch. Your settings are kept and come back when you turn this mode off.
Тема‖Тема‖Theme
Цвет‖Колір‖Colour
Как выглядит‖Як виглядає‖Preview
Визуализация выключена.‖Візуалізацію вимкнено.‖Visualisation is off.
Включите песню, чтобы увидеть движение.‖Увімкніть пісню, щоб побачити рух.‖Play a song to see it move.
Цвета‖Кольори‖Colours
низкие‖низькі‖low
тихо‖тихо‖quiet
высокие‖високі‖high
громко‖гучно‖loud
Режим‖Режим‖Mode
На главном экране нажатие на визуализацию меняет режим, долгое нажатие — цвета.‖На головному екрані натискання на візуалізацію змінює режим, довге натискання — кольори.‖On the main screen a tap on the visualisation changes the mode, a long press changes the colours.
Заставка‖Заставка‖Screensaver
Включать заставку‖Вмикати заставку‖Use the screensaver
Если играет музыка и вы столько не касаетесь экрана, визуализация открывается на весь экран. Нажатие возвращает плеер. Поверх списков, настроек и текста песни заставка не появляется.‖Якщо грає музика і ви стільки не торкаєтеся екрана, візуалізація відкривається на весь екран. Натискання повертає плеєр. Поверх списків, налаштувань і тексту пісні заставка не з’являється.‖When music plays and you do not touch the screen for this long, the visualisation fills the screen. A tap brings the player back. It does not appear over lists, settings or lyrics.
10 секунд‖10 секунд‖10 seconds
20 секунд‖20 секунд‖20 seconds
30 секунд‖30 секунд‖30 seconds
1 минута‖1 хвилина‖1 minute
Как на главном экране‖Як на головному екрані‖Same as the main screen
Не гасить экран во время заставки‖Не гасити екран під час заставки‖Keep the screen on
Если выключено, iPhone погаснет сам через время из своих настроек («Экран и яркость → Автоблокировка»), музыка при этом играет дальше. Если включено, экран не гаснет и батарея садится быстрее.‖Якщо вимкнено, iPhone згасне сам через час зі своїх налаштувань («Екран і яскравість → Автоблокування»), музика при цьому грає далі. Якщо увімкнено, екран не гасне і батарея сідає швидше.‖If off, the iPhone dims by its own setting (Display & Brightness → Auto-Lock) and the music goes on. If on, the screen stays lit and the battery drains faster.
Показать сейчас‖Показати зараз‖Show now
Сейчас в плеере‖Зараз у плеєрі‖In the player now
В избранном‖В обраному‖Favourites
Плейлисты‖Плейлисти‖Playlists
Общий размер файлов‖Загальний розмір файлів‖Total file size
%.0f МБ‖%.0f МБ‖%.0f MB
Папки‖Папки‖Folders
Искать новые песни при запуске‖Шукати нові пісні під час запуску‖Look for new songs at start
Папок: {}. Песни, которые вы убрали из плеера, при обновлении не возвращаются.‖Папок: {}. Пісні, які ви прибрали з плеєра, під час оновлення не повертаються.‖Folders: {}. Songs you removed from the player do not come back on refresh.
Ищу…‖Шукаю…‖Looking…
Обновить сейчас‖Оновити зараз‖Refresh now
Добавить‖Додати‖Add
Папку целиком‖Папку цілком‖Whole folder
Песни не копируются: плеер играет их там, где они лежат в «Файлах». Удаление из списка эти файлы не трогает; удаляются только записи радио и песни, присланные по Wi-Fi. Если переместить или удалить файл, песня перестанет открываться.‖Пісні не копіюються: плеєр грає їх там, де вони лежать у «Файлах». Видалення зі списку ці файли не чіпає; видаляються лише записи радіо й пісні, надіслані по Wi-Fi. Якщо перемістити або видалити файл, пісня перестане відкриватися.‖Songs are not copied: the player plays them where they are in Files. Removing a song from the list does not touch these files; only radio recordings and songs sent over Wi-Fi are deleted. If a file is moved or deleted, the song stops opening.
Искать обложки в интернете‖Шукати обкладинки в інтернеті‖Find covers online
Для песен без своей обложки плеер ищет её в каталоге iTunes. Туда отправляются только исполнитель, альбом и название песни. Найденная обложка сохраняется и дальше видна без интернета.‖Для пісень без власної обкладинки плеєр шукає її в каталозі iTunes. Туди надсилаються лише виконавець, альбом і назва пісні. Знайдена обкладинка зберігається й надалі видно без інтернету.‖For songs without a cover the player looks in the iTunes catalogue. Only the artist, album and song title are sent there. A found cover is saved and then shows without the internet.
Библиотека‖Бібліотека‖Library
Найдено обложек: {}. Без обложки: ‖Знайдено обкладинок: {}. Без обкладинки: ‖Covers found: {}. Without a cover:
Идёт поиск, осталось {}. iTunes отвечает не чаще раза в 3 секунды, так что это займёт несколько минут.‖Триває пошук, залишилося {}. iTunes відповідає не частіше ніж раз на 3 секунди, тож це займе кілька хвилин.‖Searching, {} left. iTunes answers at most once in 3 seconds, so this takes a few minutes.
Найти для всей библиотеки‖Знайти для всієї бібліотеки‖Find for the whole library
Показывать текст вместо обложки‖Показувати текст замість обкладинки‖Show lyrics instead of the cover
Текст открывается и кнопкой с облачком внизу главного экрана. Строки с временем подсвечиваются в такт песне, нажатие на строку перематывает к ней.‖Текст відкривається і кнопкою з хмаринкою внизу головного екрана. Рядки з часом підсвічуються в такт пісні, натискання на рядок перемотує до нього.‖The speech bubble button at the bottom of the main screen opens lyrics too. Timed lines light up with the song, a tap on a line jumps to it.
Откуда берётся текст‖Звідки береться текст‖Where lyrics come from
Из самого файла, из файла .lrc с тем же именем, с сайта lrclib.net — по нажатию «Найти в интернете» или сам, если включён поиск выше, — или вставленный вручную. На lrclib.net отправляются название, исполнитель и длительность песни.‖Із самого файлу, з файлу .lrc з тим самим ім’ям, із сайту lrclib.net — за натисканням «Знайти в інтернеті» або сам, якщо увімкнено пошук вище, — або вставлений вручну. На lrclib.net надсилаються назва, виконавець і тривалість пісні.‖From the file itself, from a .lrc file with the same name, from lrclib.net — when you tap “Find online”, or by itself if the search above is on — or pasted by hand. The title, artist and length of the song are sent to lrclib.net.
Музыкальный плеер для файлов на вашем iPhone.‖Музичний плеєр для файлів на вашому iPhone.‖A music player for the files on your iPhone.
Что уходит в интернет‖Що йде в інтернет‖What goes online
Волна обращается к интернету только для того, что вы нажали или включили. Разработчик Волны не получает ничего.‖Волна звертається до інтернету лише для того, що ви натиснули або увімкнули. Розробник Волни не отримує нічого.‖Volna goes online only for what you tapped or turned on. The developer of Volna receives nothing.
Обложки: исполнитель, альбом и название песни уходят в iTunes, если включён поиск обложек, а для песен на радио — если включены обложки для радио.‖Обкладинки: виконавець, альбом і назва пісні надсилаються в iTunes, якщо увімкнено пошук обкладинок, а для пісень на радіо — якщо увімкнено обкладинки для радіо.‖Covers: the artist, album and song title go to iTunes if cover search is on, and for songs on the radio, if covers for the radio are on.
Фото исполнителей: имя исполнителя уходит в Deezer, если включён их поиск.‖Фото виконавців: ім’я виконавця надсилається в Deezer, якщо увімкнено їх пошук.‖Artist photos: the artist's name goes to Deezer if their search is on.
Тексты: название, исполнитель и длительность песни уходят на lrclib.net, когда вы ищете текст или включён его автопоиск.‖Тексти: назва, виконавець і тривалість пісні надсилаються на lrclib.net, коли ви шукаєте текст або увімкнено його автопошук.‖Lyrics: the song title, artist and length go to lrclib.net when you look for lyrics or their automatic search is on.
Shazam: цифровой отпечаток звука радио, а не сама запись, уходит в Apple, только когда вы просите узнать песню.‖Shazam: цифровий відбиток звуку радіо, а не сам запис, надсилається в Apple, лише коли ви просите впізнати пісню.‖Shazam: a digital fingerprint of the radio's sound, not the recording itself, goes to Apple only when you ask to recognise a song.
ListenBrainz: исполнитель, название, альбом и длительность прослушанных песен уходят на listenbrainz.org, только если вы его подключили. Радио не отправляется.‖ListenBrainz: виконавець, назва, альбом і тривалість прослуханих пісень надсилаються на listenbrainz.org, лише якщо ви його підключили. Радіо не надсилається.‖ListenBrainz: the artist, title, album and length of the songs you listened to go to listenbrainz.org only if you connected it. The radio is not sent.
Радио: Волна подключается к серверам станций и загружает их логотипы. Каталог станций скачивается с GitHub, когда вы его открываете. Для станции без логотипа адрес её потока уходит в каталог Radio Browser, а значок ищется и на сайте станции.‖Радіо: Волна підключається до серверів станцій і завантажує їхні логотипи. Каталог станцій завантажується з GitHub, коли ви його відкриваєте. Для станції без логотипа адреса її потоку надсилається в каталог Radio Browser, а значок шукається й на сайті станції.‖Radio: Volna connects to the servers of the stations and downloads their logos. The station catalog is downloaded from GitHub when you open it. For a station without a logo, the address of its stream goes to the Radio Browser directory, and the icon is looked for on the station's site too.
Музыка, записи радио, плейлисты и статистика остаются на телефоне.‖Музика, записи радіо, плейлисти та статистика залишаються на телефоні.‖Music, radio recordings, playlists and statistics stay on the phone.
Ничего не играет‖Нічого не грає‖Nothing is playing
Предыдущая‖Попередня‖Previous
Следующая‖Наступна‖Next
Название песни‖Назва пісні‖Song title
Ровно‖Рівно‖Flat
Бас‖Бас‖Bass
Рок‖Рок‖Rock
Поп‖Поп‖Pop
Вокал‖Вокал‖Vocal
Джаз‖Джаз‖Jazz
Классика‖Класика‖Classical
Электроника‖Електроніка‖Electronic
Верха‖Верхи‖Treble
Янтарь‖Бурштин‖Amber
Мята‖М’ята‖Mint
Коралл‖Корал‖Coral
Лаванда‖Лаванда‖Lavender
Небо‖Небо‖Sky
Роза‖Троянда‖Rose
Альбомы‖Альбоми‖Albums
Аудио‖Аудіо‖Audio
Графика‖Графіка‖Graphics
Музыка‖Музика‖Music
Прочее‖Інше‖Other
файл .lrc‖файл .lrc‖.lrc file
из файла‖з файлу‖from the file
добавлен вручную‖додано вручну‖added by hand
lrclib.net · синхронный‖lrclib.net · синхронний‖lrclib.net · synced
Язык‖Мова‖Language
«Как в системе» берёт язык из настроек iPhone.‖«Як у системі» бере мову з налаштувань iPhone.‖“Same as iPhone” takes the language from the iPhone settings.
Названия песен и исполнителей не переводятся.‖Назви пісень і виконавців не перекладаються.‖Names of songs and artists are not translated.
Путь звука‖Шлях звуку‖Sound path
Показывает по шагам, что происходит со звуком от файла до наушников.‖Показує крок за кроком, що відбувається зі звуком від файлу до навушників.‖Shows step by step what happens to the sound from the file to the headphones.
динамики iPhone‖динаміки iPhone‖iPhone speakers
разговорный динамик‖розмовний динамік‖earpiece
наушники по проводу‖навушники по дроту‖wired headphones
Bluetooth, режим звонка‖Bluetooth, режим дзвінка‖Bluetooth, call mode
машина (CarPlay)‖автомобіль (CarPlay)‖car (CarPlay)
линейный выход‖лінійний вихід‖line out
со сжатием‖зі стисненням‖compressed
Распаковка‖Розпакування‖Decoding
внутри плеера звук 32-битный‖усередині плеєра звук 32-бітний‖the player works in 32 bit
пересчитывается‖перераховується‖resampled
без пересчёта‖без перерахунку‖not resampled
ничего не меняет‖нічого не змінює‖changes nothing
обработка обойдена‖обробку обійдено‖processing bypassed
Громкость iPhone‖Гучність iPhone‖iPhone volume
Устройство‖Пристрій‖Device
На выходе‖На виході‖At the output
задержка {} мс‖затримка {} мс‖latency {} ms
моно‖моно‖mono
стерео‖стерео‖stereo
каналов: {}‖каналів: {}‖channels: {}
эквалайзер‖еквалайзер‖equaliser
баланс‖баланс‖balance
скорость‖швидкість‖speed
лимитер‖лімітер‖limiter
Включите песню, чтобы увидеть весь путь.‖Увімкніть пісню, щоб побачити весь шлях.‖Play a song to see the whole path.
По Bluetooth звук сжимается ещё раз перед отправкой, поэтому без потерь он не дойдёт. Каким способом, iPhone приложениям не сообщает (обычно AAC).‖По Bluetooth звук стискається ще раз перед надсиланням, тому без втрат він не дійде. Яким способом, iPhone застосункам не повідомляє (зазвичай AAC).‖Over Bluetooth the sound is compressed once more before it is sent, so it cannot arrive lossless. The iPhone does not tell apps how (usually AAC).
Наушники в режиме звонка: звук сильно упрощён. Закройте приложение, которое использует микрофон.‖Навушники в режимі дзвінка: звук сильно спрощено. Закрийте застосунок, який використовує мікрофон.‖The headphones are in call mode: the sound is much simpler. Close the app that uses the microphone.
Динамики iPhone работают на своей частоте. Чтобы услышать файл без потерь, нужны наушники по проводу или ЦАП.‖Динаміки iPhone працюють на своїй частоті. Щоб почути файл без втрат, потрібні навушники по дроту або ЦАП.‖The iPhone speakers have their own rate. To hear a lossless file you need wired headphones or a DAC.
По AirPlay звук передаётся по Wi-Fi. В каком виде он доходит, iPhone приложениям не сообщает.‖По AirPlay звук передається через Wi-Fi. У якому вигляді він доходить, iPhone застосункам не повідомляє.‖AirPlay sends the sound over Wi-Fi. The iPhone does not tell apps in what form it arrives.
Звук идёт по проводу, но частота пересчитана.‖Звук іде по дроту, але частоту перераховано.‖The sound goes over a wire, but it is resampled.
Звук идёт по проводу на частоте песни.‖Звук іде по дроту на частоті пісні.‖The sound goes over a wire at the sample rate of the song.
ЦАП работает не на частоте песни, она пересчитывается. Включите «Подстраивать вывод под файл»; если уже включено, ЦАП такую частоту не умеет.‖ЦАП працює не на частоті пісні, вона перераховується. Увімкніть «Підлаштовувати вивід під файл»; якщо вже увімкнено, ЦАП такої частоти не вміє.‖The DAC does not run at the rate of the song, so it is resampled. Turn on “Match the output to the file”; if it is on already, the DAC does not support this rate.
Частота песни сохранена, но плеер меняет звук обработкой. Чтобы убрать её, включите «Прямой вывод».‖Частоту пісні збережено, але плеєр змінює звук обробкою. Щоб прибрати її, увімкніть «Прямий вивід».‖The rate of the song is kept, but the player changes the sound. To avoid that, turn on “Direct output”.
Песня уходит на ЦАП на своей частоте, плеер ничего не меняет. Разрядность на выходе iPhone не сообщает, громкость лучше держать на 100%.‖Пісня йде на ЦАП на своїй частоті, плеєр нічого не змінює. Розрядність на виході iPhone не повідомляє, гучність краще тримати на 100%.‖The song reaches the DAC at its own rate and the player changes nothing. The iPhone does not report the output bit depth; keep the volume at 100%.
Что получаем‖Що отримуємо‖What you get
Выбрать устройство‖Вибрати пристрій‖Choose a device
Музыка на паузе: ЦАП переключится на частоту песни, когда она заиграет.‖Музика на паузі: ЦАП перемкнеться на частоту пісні, коли вона заграє.‖The music is paused: the DAC switches to the rate of the song when it plays.
Плеер ещё не готов‖Плеєр ще не готовий‖The player is not ready yet
В избранном пока пусто‖В обраному поки порожньо‖There are no favourites yet
Играю избранное‖Граю обране‖Playing favourites
В плеере пока нет песен‖У плеєрі поки немає пісень‖There are no songs in the player yet
Играю вперемешку‖Граю уперемішку‖Shuffling
Продолжаю‖Продовжую‖Resuming
Такой песни в плеере нет‖Такої пісні в плеєрі немає‖There is no such song in the player
Играю «{}»‖Граю «{}»‖Playing “{}”
Такого исполнителя в плеере нет‖Такого виконавця в плеєрі немає‖There is no such artist in the player
Такого плейлиста нет‖Такого плейлиста немає‖There is no such playlist
Плейлист пуст‖Плейлист порожній‖The playlist is empty
Siri и команды‖Siri та команди‖Siri and Shortcuts
Что можно сказать‖Що можна сказати‖What you can say
Включи избранное в Волне‖Включи избранное в Волне‖Play favourites in Volna
Перемешай музыку в Волне‖Перемешай музыку в Волне‖Shuffle music in Volna
Включи музыку в Волне‖Включи музыку в Волне‖Play music in Volna
Включи песню … в Волне‖Включи песню … в Волне‖Play the song … in Volna
Включи исполнителя … в Волне‖Включи исполнителя … в Волне‖Play the artist … in Volna
Включи плейлист … в Волне‖Включи плейлист … в Волне‖Play the playlist … in Volna
Название плеера в фразе обязательно. Пауза, следующая песня и громкость работают и без него, для того, что уже играет.‖Назва плеєра у фразі обов’язкова. Пауза, наступна пісня та гучність працюють і без неї, для того, що вже грає.‖The name of the player has to be in the phrase. Pause, next song and volume work without it for what is already playing.
Фразы работают на языке Siri: русском или английском. Украинского у Siri пока нет.‖Фрази працюють мовою Siri: російською або англійською. Української в Siri поки немає.‖Phrases work in the language of Siri: Russian or English. Siri has no Ukrainian yet.
Команды‖Команди‖Shortcuts
Эти же действия есть в приложении «Команды»: там их можно повесить на кнопку «Действие» или в автоматизацию.‖Ці ж дії є в застосунку «Команди»: там їх можна призначити кнопці «Дія» або додати в автоматизацію.‖The same actions are in the Shortcuts app, where they can go on the Action button or into an automation.
Исходный звук уже сжат с потерями, а по Bluetooth звук сжимается ещё раз. Каким способом, iPhone приложениям не сообщает (обычно AAC).‖Вихідний звук уже стиснутий із втратами, а по Bluetooth він стискається ще раз. Яким способом, iPhone застосункам не повідомляє (зазвичай AAC).‖The source is already lossy, and over Bluetooth the sound is compressed once more. The iPhone does not tell apps how (usually AAC).
Исходный звук сжат с потерями, лучше него на выходе не станет. Динамики iPhone работают на своей частоте, в таком случае это почти не слышно.‖Вихідний звук стиснутий із втратами, кращим за нього звук на виході не стане. Динаміки iPhone працюють на своїй частоті, у такому разі це майже не чутно.‖The source is lossy, the output cannot be better than it. The iPhone speakers have their own rate, with such sound it can hardly be heard.
Исходный звук сжат с потерями, лучше него на выходе не станет.‖Вихідний звук стиснутий із втратами, кращим за нього звук на виході не стане.‖The source is lossy, the output cannot be better than it.
Радио‖Радіо‖Radio
Избранное‖Обране‖Favourites
Станции‖Станції‖Stations
Как добавлены‖Як додано‖As added
Стрелки рядом с поиском сортируют станции в каждой группе: как добавлены, по алфавиту или те, что слушаете чаще, — наверх.‖Стрілки поруч із пошуком сортують станції в кожній групі: як додано, за абеткою або ті, що слухаєте найчастіше, — нагору.‖The arrows next to the search sort the stations in each group: as added, A to Z, or the most listened at the top.
Свои группы: «…» у станции → «Перенести в группу» или «Новая группа…». Нажатие на название группы сворачивает её, «…» рядом переименовывает.‖Свої групи: «…» біля станції → «Перенести в групу» або «Нова група…». Натискання на назву групи згортає її, «…» поруч перейменовує.‖Your own groups: «…» by a station → «Move to group» or «New group…». A tap on a group's name folds it; the «…» next to it renames it.
По алфавиту‖За абеткою‖A to Z
Чаще слушаю‖Слухаю найчастіше‖Most listened
Сортировка: {}‖Сортування: {}‖Sort: {}
Переименовать группу‖Перейменувати групу‖Rename the group
Название группы‖Назва групи‖Group name
Кнопка «Радио» для Пункта управления и экрана блокировки: включает последнюю станцию, а если радио играет — ставит на паузу.‖Кнопка «Радіо» для Пункту керування та екрана блокування: вмикає останню станцію, а якщо радіо грає — ставить на паузу.‖A Radio button for Control Centre and the Lock Screen: plays the last station, or pauses the radio if it is on.
Радио: группу нельзя переименовать в название другой группы — станции двух групп больше не смешиваются случайно.‖Радіо: групу не можна перейменувати на назву іншої групи — станції двох груп більше не змішуються випадково.‖Radio: a group can no longer be renamed to another group’s name, so the stations of two groups don’t get mixed by accident.
Название не должно совпадать с другой группой‖Назва не має збігатися з іншою групою‖The name must differ from the other groups
Развернуть группу {}‖Розгорнути групу {}‖Open the group {}
Свернуть группу {}‖Згорнути групу {}‖Fold the group {}
Убрать группу‖Прибрати групу‖Remove the group
Действия с группой‖Дії з групою‖Group actions
Новая группа…‖Нова група…‖New group…
Новая группа‖Нова група‖New group
Без группы‖Без групи‖No group
Перенести в группу‖Перенести в групу‖Move to group
Перенести‖Перенести‖Move
Станция «{}» перейдёт в новую группу.‖Станція «{}» перейде в нову групу.‖The station «{}» will move to the new group.
Вернуться к песням‖Повернутися до пісень‖Back to the songs
Добавить по ссылке‖Додати за посиланням‖Add by link
Добавить список станций‖Додати список станцій‖Add a list of stations
Это поток HLS, а не список станций‖Це потік HLS, а не список станцій‖This is an HLS stream, not a list of stations
В этом списке нет ссылок на станции‖У цьому списку немає посилань на станції‖There are no links to stations in this list
Добавлено станций: {}‖Додано станцій: {}‖Stations added: {}
пропущено строк: {}‖пропущено рядків: {}‖lines skipped: {}
Это не похоже на ссылку‖Це не схоже на посилання‖This does not look like a link
Станция «{}» добавлена‖Станцію «{}» додано‖Station “{}” added
Эта станция уже есть‖Така станція вже є‖This station is already there
Не удалось открыть ссылку: {}‖Не вдалося відкрити посилання: {}‖Could not open the link: {}
станции по этой ссылке больше нет‖станції за цим посиланням більше немає‖there is no station at this link any more
станция отвечает ошибкой {}‖станція відповідає помилкою {}‖the station answers with error {}
этот вид HLS не поддерживается‖цей вид HLS не підтримується‖this kind of HLS is not supported
потоки OGG и Opus пока не поддерживаются‖потоки OGG і Opus поки не підтримуються‖OGG and Opus streams are not supported yet
это видео, а не радио‖це відео, а не радіо‖this is video, not radio
по этой ссылке не радиопоток‖за цим посиланням не радіопотік‖there is no radio stream at this link
формат этого потока не распознан‖формат цього потоку не розпізнано‖the format of this stream is not recognised
станция прервала передачу‖станція перервала передачу‖the station stopped sending
Прямой эфир‖Прямий ефір‖Live
Подключаюсь…‖Підключаюся…‖Connecting…
≈ {} МБ/ч‖≈ {} МБ/год‖≈ {} MB/h
≈ %.1f ГБ/ч‖≈ %.1f ГБ/год‖≈ %.1f GB/h
Заполняю буфер: {} из {} с‖Заповнюю буфер: {} з {} с‖Buffering: {} of {} s
буфер‖буфер‖buffer
Открыть в плеере‖Відкрити в плеєрі‖Open in the player
Что нового‖Що нового‖What's new
Путь звука и Hi-res‖Шлях звуку й Hi-res‖Sound path and Hi-res
Вывод звука‖Вивід звуку‖Sound output
Версия {}‖Версія {}‖Version {}
Версия ‖Версія ‖Version 
Статистика радио: сколько времени вы слушали каждую станцию. Время радио входит и в общее время, и в график недели.‖Статистика радіо: скільки часу ви слухали кожну станцію. Час радіо входить і до загального часу, і до графіка тижня.‖Radio statistics: how long you listened to each station. Radio time also counts in the total and in the week chart.
В настройках появился раздел «Что нового».‖У налаштуваннях з’явився розділ «Що нового».‖Settings have a new "What's new" section.
Справка стоит рядом с разделом «О приложении».‖Довідка стоїть поруч із розділом «Про застосунок».‖Help now sits next to "About".
Раздел «Наушники» переименован в «Вывод звука»: под названием видно, что подключено сейчас.‖Розділ «Навушники» перейменовано на «Вивід звуку»: під назвою видно, що підключено зараз.‖"Headphones" is now "Sound output": under the name you can see what is connected now.
«Путь звука» и «Hi-res и вывод» объединены в один раздел.‖«Шлях звуку» і «Hi-res і вивід» об’єднано в один розділ.‖"Sound path" and "Hi-res and output" are now one section.
Открытое меню «…» в списке радио больше не мерцает, пока играет станция.‖Відкрите меню «…» у списку радіо більше не мерехтить, поки грає станція.‖The open "…" menu in the radio list no longer flickers while a station plays.
CarPlay: если при подключении что-то играет, сразу открывается экран «Сейчас играет».‖CarPlay: якщо під час підключення щось грає, одразу відкривається екран «Зараз грає».‖CarPlay: if something is playing when you connect, the Now Playing screen opens at once.
Логотипы станций: поиск берёт самую чёткую картинку, а в меню станции есть пункт «Найти логотип получше».‖Логотипи станцій: пошук бере найчіткіше зображення, а в меню станції є пункт «Знайти кращий логотип».‖Station logos: the search takes the sharpest picture, and the station menu has "Find a better logo".
Высокие частоты, ширина стерео и реверберация с готовыми помещениями.‖Високі частоти, ширина стерео та реверберація з готовими приміщеннями.‖Treble, stereo width and reverb with ready-made rooms.
Новые форматы без конвертации: APE, WavPack, Musepack и TTA.‖Нові формати без конвертації: APE, WavPack, Musepack і TTA.‖New formats without conversion: APE, WavPack, Musepack and TTA.
Фото исполнителей на вкладке «Исполнители» (можно выключить в настройках).‖Фото виконавців на вкладці «Виконавці» (можна вимкнути в налаштуваннях).‖Artist photos on the Artists tab (can be turned off in settings).
Кнопки очереди закреплены вверху и не прокручиваются вместе со списком.‖Кнопки черги закріплені вгорі й не прокручуються разом зі списком.‖The queue buttons are pinned at the top and no longer scroll with the list.
Импорт плейлистов .m3u, .m3u8, .pls, .wpl и .xspf.‖Імпорт плейлистів .m3u, .m3u8, .pls, .wpl і .xspf.‖Import of .m3u, .m3u8, .pls, .wpl and .xspf playlists.
Теги ReplayGain: громкость из файла по треку или по альбому.‖Теги ReplayGain: гучність із файлу за треком або за альбомом.‖ReplayGain tags: loudness from the file, by track or by album.
Альбом, исполнителя или плейлист можно поставить в очередь следующим или в конец.‖Альбом, виконавця чи плейлист можна поставити в чергу наступним або в кінець.‖An album, artist or playlist can be queued next or at the end.
Редактор тегов: номер трека, жанр и своя обложка из фото.‖Редактор тегів: номер треку, жанр і власна обкладинка з фото.‖Tag editor: track number, genre and your own cover from a photo.
CarPlay: песни, плейлисты и радио на экране машины.‖CarPlay: пісні, плейлисти й радіо на екрані авто.‖CarPlay: songs, playlists and radio on the car screen.
Радио · {}‖Радіо · {}‖Radio · {}
Здесь появятся станции, которые вы слушаете чаще всего.‖Тут з’являться станції, які ви слухаєте найчастіше.‖The stations you listen to most will show up here.
Найти логотип получше‖Знайти кращий логотип‖Find a better logo
Логотипы‖Логотипи‖Logos
Распознать песню‖Розпізнати пісню‖Recognise the song
Распознанные песни‖Розпізнані пісні‖Recognised songs
Перевести‖Перекласти‖Translate
Кроссфид для наушников (Обработка звука) подмешивает в каждое ухо немного другого канала, как от колонок в комнате: меньше устаёшь от старых записей.‖Кросфід для навушників (Обробка звуку) підмішує в кожне вухо трохи іншого каналу, як від колонок у кімнаті: менше втомлюєшся від старих записів.‖Headphone crossfeed (Sound processing) mixes a little of the other channel into each ear, as from speakers in a room: old recordings are less tiring.
Поделиться карточкой‖Поділитися карткою‖Share as a card
Поделиться этой строкой‖Поділитися цим рядком‖Share this line
Поделиться‖Поділитися‖Share
Карточка песни‖Картка пісні‖Song card
Строка из текста песни‖Рядок із тексту пісні‖A line of the lyrics
плеер для iPhone‖плеєр для iPhone‖player for iPhone
Карточка песни для сторис и мессенджеров: кнопка со стрелкой рядом с сердечком на экране плеера, «⋯» у песни → «Поделиться карточкой», или долгое нажатие на строку текста. Картинка рисуется на телефоне.‖Картка пісні для сторіс і месенджерів: кнопка зі стрілкою поруч із сердечком на екрані плеєра, «⋯» біля пісні → «Поділитися карткою», або довге натискання на рядок тексту. Картинка малюється на телефоні.‖A song card for stories and messengers: the arrow button next to the heart on the player screen, “⋯” by the song → “Share as a card”, or a long press on a line of the lyrics. The picture is drawn on the phone.
DR — разброс громкости в песне, как у TT DR Meter: чем больше число, тем живее звук. Показывается под названием песни и у альбома, считается вместе с громкостью.‖DR — розкид гучності в пісні, як у TT DR Meter: що більше число, то живіший звук. Показується під назвою пісні та в альбомі, рахується разом із гучністю.‖DR is the dynamic range of a song, as the TT DR Meter gives it: the bigger, the livelier the sound. Shown under the song's title and for albums, measured with the loudness.
Скрыть перевод‖Сховати переклад‖Hide the translation
Перевожу…‖Перекладаю…‖Translating…
Текст уже на языке приложения‖Текст уже мовою застосунку‖The lyrics are already in the app's language
Не удалось перевести текст‖Не вдалося перекласти текст‖Could not translate the lyrics
Текст песни можно перевести на язык приложения: «…» → «Перевести». Переводит сам iPhone, без интернета, после скачивания языка.‖Текст пісні можна перекласти мовою застосунку: «…» → «Перекласти». Перекладає сам iPhone, без інтернету, після завантаження мови.‖The lyrics can be translated into the app's language: “…” → “Translate”. The iPhone translates by itself, offline, once the language is downloaded.
Радио: список распознанных песен — значок Shazam вверху панели радио. Видно станцию и время, нажатие открывает песню в Apple Music или Shazam.‖Радіо: список розпізнаних пісень — значок Shazam угорі панелі радіо. Видно станцію й час, натискання відкриває пісню в Apple Music або Shazam.‖Radio: a list of recognised songs — the Shazam icon at the top of the radio panel. It shows the station and the time; a tap opens the song in Apple Music or Shazam.
Кроссфид для наушников в настройках звука: немного смешивает каналы, как у колонок, и старые стереозаписи меньше утомляют.‖Кросфід для навушників у налаштуваннях звуку: трохи змішує канали, як у колонок, і старі стереозаписи менше втомлюють.‖Crossfeed for headphones in the sound settings: it blends the channels a little, like speakers do, so old stereo recordings tire you less.
Меню «…» в тексте песни больше не мигает, пока играет музыка.‖Меню «…» у тексті пісні більше не блимає, поки грає музика.‖The «…» menu in the lyrics no longer flickers while music plays.
Кнопка «Поделиться» рядом с сердечком на экране плеера: карточка песни со строкой, которую сейчас поют. Выключается в Оформление → «Кнопки плеера».‖Кнопка «Поділитися» поруч із сердечком на екрані плеєра: картка пісні з рядком, який зараз співають. Вимикається в Оформлення → «Кнопки плеєра».‖A «Share» button next to the heart on the player screen: the song card with the line being sung. Turn it off in Appearance → «Player buttons».
Радио: сортировка станций — стрелки рядом с поиском: как добавлены, по алфавиту или чаще слушаю.‖Радіо: сортування станцій — стрілки поруч із пошуком: як додано, за абеткою або найчастіше слухаю.‖Radio: sorting stations — the arrows next to the search: as added, A to Z or most listened.
Радио: свои группы. «…» у станции → «Перенести в группу», группу можно переименовать, а нажатие на её название сворачивает её.‖Радіо: свої групи. «…» біля станції → «Перенести в групу», групу можна перейменувати, а натискання на її назву згортає її.‖Radio: your own groups. «…» by a station → «Move to group»; a group can be renamed, and a tap on its name folds it.
Кнопка «Поделиться» рядом с сердечком‖Кнопка «Поділитися» поруч із сердечком‖The «Share» button next to the heart
Перевод текста песни прямо на телефоне: меню «…» в тексте → «Перевести». Перевод стоит под каждой строкой.‖Переклад тексту пісні просто на телефоні: меню «…» у тексті → «Перекласти». Переклад стоїть під кожним рядком.‖Lyrics translation right on the phone: the «…» menu in the lyrics → «Translate». The translation sits under each line.
DR — насколько живой звук у песни: число под названием и в шапке альбома. Чем больше, тем меньше песню «пережали».‖DR — наскільки живий звук у пісні: число під назвою і в шапці альбому. Що більше, то менше пісню «перетиснули».‖DR — how lively a song sounds: a number under the title and in the album header. The higher it is, the less the song was squashed.
Карточка песни для сторис и мессенджеров: обложка, название и строка из текста. Меню песни или текста → «Поделиться карточкой».‖Картка пісні для сторіс і месенджерів: обкладинка, назва й рядок із тексту. Меню пісні або тексту → «Поділитися карткою».‖A song card for stories and messengers: the cover, the title and a line of the lyrics. The song or lyrics menu → «Share card».
Очистить список‖Очистити список‖Clear the list
Очистить список распознанных песен?‖Очистити список розпізнаних пісень?‖Clear the list of recognised songs?
Скопировать название‖Скопіювати назву‖Copy the title
Здесь появятся песни, которые вы распознали на радио значком Shazam рядом с названием станции.‖Тут з’являться пісні, які ви розпізнали на радіо значком Shazam біля назви станції.‖Songs you recognise on the radio with the Shazam icon next to the station's name will show up here.
Нажатие открывает песню в Apple Music или Shazam. Смахните влево, чтобы удалить.‖Натискання відкриває пісню в Apple Music або Shazam. Змахніть ліворуч, щоб видалити.‖A tap opens the song in Apple Music or Shazam. Swipe left to delete.
Распознанные песни собираются в список: значок Shazam вверху панели радио. Нажатие открывает песню в Apple Music или Shazam.‖Розпізнані пісні збираються в список: значок Shazam угорі панелі радіо. Натискання відкриває пісню в Apple Music або Shazam.‖Recognised songs are collected in a list: the Shazam icon at the top of the radio panel. A tap opens the song in Apple Music or Shazam.
Запись эфира: кнопка рядом с Shazam. Каждая песня ложится отдельным файлом в Папки → «Записи радио» и в «Файлы» → «Волна» → Radio. Убрать кнопку: Настройки → Оформление.‖Запис ефіру: кнопка поруч із Shazam. Кожна пісня лягає окремим файлом у Папки → «Записи радіо» та у «Файли» → «Волна» → Radio. Прибрати кнопку: Налаштування → Оформлення.‖Recording: the button next to Shazam. Every song becomes a separate file in Folders → “Radio recordings” and in Files → Volna → Radio. To remove the button: Settings → Appearance.
Радио: значок Shazam рядом с названием станции распознаёт песню, если станция её не называет. Плеер слушает около 12 секунд, а потом находит обложку и текст.‖Радіо: значок Shazam біля назви станції розпізнає пісню, якщо станція її не називає. Плеєр слухає близько 12 секунд, а потім знаходить обкладинку й текст.‖Radio: the Shazam icon next to the station's name recognises the song when the station does not name it. The player listens for about 12 seconds, then finds the cover and lyrics.
Лёгкий‖Легкий‖Light
Средний‖Середній‖Medium
Сильный‖Сильний‖Strong
кроссфид‖кросфід‖crossfeed
Кроссфид для наушников‖Кросфід для навушників‖Headphone crossfeed
Каждое ухо слышит и другой канал, тише и мягче, как от колонок в комнате. Голова меньше устаёт от старых записей, где инструменты разведены строго влево и вправо.‖Кожне вухо чує й інший канал, тихіше та м’якше, як від колонок у кімнаті. Голова менше втомлюється від старих записів, де інструменти рознесені строго ліворуч і праворуч.‖Each ear also hears the other channel, quieter and softer, as from speakers in a room. Less tiring with old recordings where instruments are panned hard left and right.
Значок Shazam рядом с названием станции распознаёт песню, если станция её не называет: плеер слушает около 12 секунд. Обложка и текст находятся, если включены обложки и тексты для радио.‖Значок Shazam біля назви станції розпізнає пісню, якщо станція її не називає: плеєр слухає близько 12 секунд. Обкладинка й текст знаходяться, якщо увімкнено обкладинки й тексти для радіо.‖The Shazam icon next to the station's name recognises the song when the station does not name it: the player listens for about 12 seconds. The cover and lyrics are found when covers and lyrics for the radio are on.
Песня не распознана‖Пісню не розпізнано‖Song not recognised
Распознавание песни на радио исправлено: Shazam получает отпечаток нужной длины. Если он всё же не ответит, на экране будет номер ошибки.‖Розпізнавання пісні на радіо виправлено: Shazam отримує відбиток потрібної довжини. Якщо він усе ж не відповість, на екрані буде номер помилки.‖Song recognition on the radio is fixed: Shazam gets a fingerprint of the right length. If it still does not answer, the error number is shown.
Shazam не ответил (ошибка {})‖Shazam не відповів (помилка {})‖Shazam did not answer (error {})
Не удалось распознать: нет связи‖Не вдалося розпізнати: немає зв’язку‖Could not recognise: no connection
Поиск логотипов станций стал намного быстрее: идёт по четыре станции сразу и не ждёт долго тех, что не отвечают.‖Пошук логотипів станцій став набагато швидшим: іде по чотири станції одразу й не чекає довго на ті, що не відповідають.‖The search for station logos is much faster: it works on four stations at once and does not wait long for those that do not answer.
Стекло интерфейса: в настройках оформления ползунок делает панели и карточки полупрозрачными, а за ними виден размытый фон из обложки. На «Выключено» всё как раньше.‖Скло інтерфейсу: у налаштуваннях оформлення повзунок робить панелі й картки напівпрозорими, а за ними видно розмите тло з обкладинки. На «Вимкнено» усе як раніше.‖Glass interface: a slider in the appearance settings makes panels and cards see-through, with a blurred cover backdrop behind them. At “Off” everything is as before.
Радио: кнопка «Логотипы» внизу списка станций ищет логотипы получше сразу для всех станций.‖Радіо: кнопка «Логотипи» внизу списку станцій шукає кращі логотипи одразу для всіх станцій.‖Radio: the “Logos” button at the bottom of the station list looks for better logos for all stations at once.
Стекло интерфейса‖Скло інтерфейсу‖Glass interface
Прозрачность панелей‖Прозорість панелей‖Panel transparency
Панели и карточки становятся полупрозрачными, а на главном экране за ними виден размытый фон из обложки. На «Выключено» они непрозрачные.‖Панелі й картки стають напівпрозорими, а на головному екрані за ними видно розмите тло з обкладинки. На «Вимкнено» вони непрозорі.‖Panels and cards become see-through, and on the main screen a blurred backdrop from the cover shows behind them. At “Off” they are solid.
Логотипы {}/{} · стоп‖Логотипи {}/{} · стоп‖Logos {}/{} · stop
Логотипов обновлено: {}‖Логотипів оновлено: {}‖Logos updated: {}
Найти логотипы‖Знайти логотипи‖Find logos
Найти логотипы получше для станций: {}? Займёт несколько минут и скачает немного данных, лучше по Wi-Fi. Не закрывайте плеер.‖Знайти кращі логотипи для станцій: {}? Займе кілька хвилин і завантажить трохи даних, краще по Wi-Fi. Не закривайте плеєр.‖Find better logos for {} stations? It takes a few minutes and downloads a little data, better on Wi-Fi. Keep the player open.
Декодеры: WavPack © David Bryant, Monkey's Audio © Matthew T. Ashland, Musepack © The Musepack Development Team; лицензия BSD, тексты лицензий внутри приложения.‖Декодери: WavPack © David Bryant, Monkey's Audio © Matthew T. Ashland, Musepack © The Musepack Development Team; ліцензія BSD, тексти ліцензій усередині застосунку.‖Decoders: WavPack © David Bryant, Monkey's Audio © Matthew T. Ashland, Musepack © The Musepack Development Team; BSD licence, the licence texts are inside the app.
не удалось разобрать файл‖не вдалося розібрати файл‖could not read the file
Во вкладке «Исполнители» видны их фото из Deezer. Это выключается там же, в Настройки → Обложки.‖У вкладці «Виконавці» видно їхні фото з Deezer. Це вимикається там само, у Налаштування → Обкладинки.‖The Artists tab shows their photos from Deezer. This is turned off in Settings → Covers too.
Больше 100% — звук шире, инструменты расходятся по сторонам. Меньше — уже, 0% — почти моно.‖Більше 100% — звук ширший, інструменти розходяться по боках. Менше — вужчий, 0% — майже моно.‖Above 100% the sound is wider, instruments move apart to the sides. Below it is narrower, 0% is almost mono.
Большой зал‖Великий зал‖Large hall
Во вкладке «Исполнители» плеер показывает фото из каталога Deezer. Туда отправляется только имя исполнителя. Найденное фото сохраняется на телефоне.‖У вкладці «Виконавці» плеєр показує фото з каталогу Deezer. Туди надсилається лише ім’я виконавця. Знайдене фото зберігається на телефоні.‖The Artists tab shows photos from the Deezer catalogue. Only the artist's name is sent there. A photo found is kept on the phone.
Выключена‖Вимкнена‖Off
Высокие‖Високі‖Treble
Добавляет эхо помещения: от маленькой комнаты до собора.‖Додає луну приміщення: від маленької кімнати до собору.‖Adds the echo of a room: from a small room to a cathedral.
Зал‖Зал‖Hall
Искать заново‖Шукати заново‖Search again
Искать фото исполнителей‖Шукати фото виконавців‖Look for artist photos
Комната‖Кімната‖Room
Маленькая комната‖Маленька кімната‖Small room
Найдено фото: {}‖Знайдено фото: {}‖Photos found: {}
Пластина‖Пластина‖Plate
Помещение‖Приміщення‖Room
Реверберация‖Реверберація‖Reverb
Сила эха‖Сила луни‖Echo level
Собор‖Собор‖Cathedral
Фото исполнителей‖Фото виконавців‖Artist photos
Ширина стерео‖Ширина стерео‖Stereo width
высокие ‖високі ‖treble 
реверберация «{}»‖реверберація «{}»‖reverb “{}”
ширина ‖ширина ‖width 
Плейлист с компьютера или из другого плеера (.m3u, .m3u8, .pls, .wpl, .xspf) добавляется через «+», как файл. Песни из него должны уже быть в Волне.‖Плейлист із комп’ютера чи з іншого плеєра (.m3u, .m3u8, .pls, .wpl, .xspf) додається через «+», як файл. Пісні з нього мають уже бути у Волні.‖A playlist from a computer or another player (.m3u, .m3u8, .pls, .wpl, .xspf) is added with "+", like a file. Its songs must already be in Volna.
Теги и обложка меняются только в Волне, сам файл остаётся как есть. «Вернуть из файла» отменяет правку.‖Теги й обкладинка змінюються лише у Волні, сам файл лишається як є. «Повернути з файлу» скасовує правку.‖Tags and cover change only in Volna, the file itself stays as it is. "Restore from the file" undoes the change.
Одинаковые песни находит Настройки → Библиотека и файлы → «Найти дубликаты».‖Однакові пісні знаходить Налаштування → Бібліотека та файли → «Знайти дублікати».‖Settings → Library and files → “Find duplicates” finds songs you have twice.
Песню, альбом, исполнителя, папку или плейлист можно поставить следующими или в конец очереди. Очередь сохраняется как плейлист.‖Пісню, альбом, виконавця, теку чи плейлист можна поставити наступними або в кінець черги. Черга зберігається як плейлист.‖A song, album, artist, folder or playlist can play next or go to the end of the queue. The queue can be saved as a playlist.
 (из тегов ReplayGain)‖ (з тегів ReplayGain)‖ (from the ReplayGain tags)
, не найдено: {}‖, не знайдено: {}‖, not found: {}
В конец очереди: ‖У кінець черги: ‖To the end of the queue: 
В очередь‖У чергу‖To the queue
В этом файле нет песен‖У цьому файлі немає пісень‖There are no songs in this file
Выбрать из «Фото»‖Вибрати з «Фото»‖Choose from Photos
Если громкость уже записана в файле (foobar2000, MusicBrainz Picard и другие программы), Волна возьмёт её оттуда. «По альбому» сохраняет разницу между тихими и громкими песнями одного альбома. Где тегов нет, работает своё измерение.‖Якщо гучність уже записана у файлі (foobar2000, MusicBrainz Picard та інші програми), Волна візьме її звідти. «За альбомом» зберігає різницю між тихими й гучними піснями одного альбому. Де тегів немає, працює власне вимірювання.‖If the loudness is already written in the file (foobar2000, MusicBrainz Picard and other programs), Volna takes it from there. By album keeps the difference between quiet and loud songs of one album. Where there are no tags, the player measures by itself.
Жанр‖Жанр‖Genre
Играть следующими‖Грати наступними‖Play next
Изменить теги и обложку…‖Змінити теги й обкладинку…‖Edit tags and cover…
Не использовать‖Не використовувати‖Off
Не удалось открыть картинку‖Не вдалося відкрити картинку‖Could not open the picture
Номер в альбоме‖Номер в альбомі‖Track number
Обложка‖Обкладинка‖Cover
Очередь {}‖Черга {}‖Queue {}
Очередь очищена‖Чергу очищено‖Queue cleared
Очистить‖Очистити‖Clear
Песен из «{}» нет в плеере. Сначала добавьте их файлы или папку‖Пісень із «{}» немає в плеєрі. Спершу додайте їхні файли або теку‖The songs of “{}” are not in the player. Add their files or folder first
Плейлист «{}»: {}‖Плейлист «{}»: {}‖Playlist “{}”: {}
По альбому‖За альбомом‖By album
По песне‖За піснею‖By song
Сохранить как плейлист‖Зберегти як плейлист‖Save as a playlist
Сыграют следующими: ‖Заграють наступними: ‖Playing next: 
Теги ReplayGain‖Теги ReplayGain‖ReplayGain tags
Теги есть у {} из {}‖Теги є в {} із {}‖Tags in {} of {}
Убрать обложку‖Прибрати обкладинку‖Remove the cover
Песен пока нет‖Пісень поки немає‖No songs yet
Добавьте музыку в Волну на iPhone.‖Додайте музику у Волну на iPhone.‖Add music to Volna on the iPhone.
Плейлистов пока нет‖Плейлистів поки немає‖No playlists yet
Станций пока нет‖Станцій поки немає‖No stations yet
Добавьте станции в Волну на iPhone.‖Додайте станції у Волну на iPhone.‖Add stations to Volna on the iPhone.
Здесь пока пусто‖Тут поки порожньо‖Nothing here yet
В машине с CarPlay Волна показывает песни, альбомы, исполнителей, плейлисты и радиостанции. Нажатие включает песню или станцию и открывает экран «Сейчас играет».‖В авто з CarPlay Волна показує пісні, альбоми, виконавців, плейлисти й радіостанції. Натискання вмикає пісню чи станцію і відкриває екран «Зараз грає».‖In a car with CarPlay, Volna shows songs, albums, artists, playlists and radio stations. A tap plays the song or station and opens the Now Playing screen.
В iTunes и, когда вы ищете текст, на lrclib.net отправятся только исполнитель и название песни. Выключить можно в настройках, в разделе «Обложки».‖В iTunes і, коли ви шукаєте текст, на lrclib.net надішлються лише виконавець і назва пісні. Вимкнути можна в налаштуваннях, у розділі «Обкладинки».‖Only the artist and the song title go to iTunes, and to lrclib.net when you search for the lyrics. You can turn it off in Settings, under Covers.
Поиск отправит исполнителя и название песни на сайт lrclib.net.‖Пошук надішле виконавця й назву пісні на сайт lrclib.net.‖The search sends the artist and the song title to lrclib.net.
Когда станция сообщает, какая песня играет, Волна ищет её обложку в iTunes. Текст ищется на lrclib.net, только когда вы нажимаете «Найти в интернете» на экране текста (кнопка с облачком). Отправляются только исполнитель и название. По умолчанию выключено.‖Коли станція повідомляє, яка пісня грає, Волна шукає її обкладинку в iTunes. Текст шукається на lrclib.net, лише коли ви натискаєте «Знайти в інтернеті» на екрані тексту (кнопка з хмаринкою). Надсилаються лише виконавець і назва. Типово вимкнено.‖When a station says what is playing, Volna looks for the cover in iTunes. The lyrics are looked for on lrclib.net only when you tap Find online on the lyrics screen (the speech bubble button). Only the artist and the title are sent. Off by default.
Не получилось сохранить изменения. Возможно, на iPhone мало места. Попробую ещё раз‖Не вдалося зберегти зміни. Можливо, на iPhone мало місця. Спробую ще раз‖Could not save the changes. The iPhone may be low on space. I will try again
Нажатие на название включает песню. Нажатие на обложку включает её и открывает плеер.‖Натискання на назву вмикає пісню. Натискання на обкладинку вмикає її й відкриває плеєр.‖Tap the name to play a song. Tap the cover to play it and open the player.
Нажатие на название включает станцию. Нажатие на логотип включает её и открывает плеер.‖Натискання на назву вмикає станцію. Натискання на логотип вмикає її й відкриває плеєр.‖Tap the name to play a station. Tap the logo to play it and open the player.
Справка‖Довідка‖Help
Что умеет Волна и где это найти.‖Що вміє Волна і де це знайти.‖What Volna can do and where to find it.
Главный экран‖Головний екран‖Main screen
Смахните обложку влево или вправо, чтобы сменить песню или станцию. Смахните вверх, чтобы открыть настройки, вниз, чтобы закрыть.‖Змахніть обкладинку ліворуч або праворуч, щоб змінити пісню чи станцію. Змахніть угору, щоб відкрити налаштування, униз, щоб закрити.‖Swipe the cover left or right to change the song or station. Swipe up to open the settings, down to close them.
Двойное нажатие на обложку ставит лайк.‖Подвійне натискання на обкладинку ставить вподобайку.‖Double-tap the cover to like the song.
Потяните волну песни, чтобы перемотать. Кнопка «A–B» под ней повторяет отрезок: первое нажатие ставит начало, второе — конец, третье выключает повтор.‖Потягніть хвилю пісні, щоб перемотати. Кнопка «A–B» під нею повторює відрізок: перше натискання ставить початок, друге — кінець, третє вимикає повтор.‖Drag the song's waveform to seek. The “A–B” button under it repeats a part: the first tap sets the start, the second the end, the third turns the repeat off.
Нажатие на визуализацию меняет её вид, долгое нажатие меняет цвета.‖Натискання на візуалізацію змінює її вигляд, довге натискання змінює кольори.‖Tap the visualisation to change it, long-press it to change its colours.
Вверху: LOSSLESS — файл без потерь. HI-RES закрашен, когда песня выше качества CD идёт на внешний ЦАП без пересчёта; контур — режим включён, но сейчас не используется. Кнопка справа выводит звук на AirPlay.‖Угорі: LOSSLESS — файл без втрат. HI-RES зафарбований, коли пісня, краща за якість CD, йде на зовнішній ЦАП без перерахунку; контур — режим увімкнено, але зараз він не використовується. Кнопка праворуч виводить звук на AirPlay.‖At the top: LOSSLESS means a lossless file. HI-RES is filled when a song better than CD goes to an external DAC without resampling; an outline means the mode is on but not in use now. The button on the right sends the sound to AirPlay.
Песни, очередь, радио, текст песни, эквалайзер, настройки и громкость.‖Пісні, черга, радіо, текст пісні, еквалайзер, налаштування й гучність.‖Songs, queue, radio, lyrics, equaliser, settings and volume.
Подсвечена кнопка того, что играет сейчас: песен или радио. Точка у эквалайзера и настроек значит, что там что-то включено.‖Підсвічена кнопка того, що грає зараз: пісень чи радіо. Крапка біля еквалайзера й налаштувань означає, що там щось увімкнено.‖The button of what is playing now lights up: songs or radio. A dot by the equaliser or the settings means something is on there.
Лишние кнопки убираются в Настройки → Оформление → «Нижнее меню».‖Зайві кнопки прибираються в Налаштування → Оформлення → «Нижнє меню».‖Buttons you do not need can be taken away in Settings → Appearance → “Bottom menu”.
Как добавить музыку‖Як додати музику‖Adding music
В списке песен «+» добавляет файлы, кнопка с папкой — папку целиком. Новые песни из добавленной папки появляются сами.‖У списку пісень «+» додає файли, кнопка з текою — теку цілком. Нові пісні з доданої теки з’являються самі.‖In the song list, “+” adds files and the folder button adds a whole folder. New songs in an added folder appear by themselves.
Файлы не копируются: плеер играет их там, где они лежат, в «Файлах» или iCloud Drive.‖Файли не копіюються: плеєр грає їх там, де вони лежать, у «Файлах» чи iCloud Drive.‖Files are not copied: the player plays them where they are, in Files or iCloud Drive.
Кнопка Wi-Fi показывает адрес для браузера на компьютере в той же сети: перетащите туда файлы или папки.‖Кнопка Wi-Fi показує адресу для браузера на комп’ютері в тій самій мережі: перетягніть туди файли чи теки.‖The Wi-Fi button shows an address for a browser on a computer in the same network: drag files or folders there.
Форматы: MP3, AAC, ALAC, FLAC, WAV, AIFF, OGG, Opus, WavPack, APE, Musepack и TTA. Альбом одним файлом с листом .cue делится на песни.‖Формати: MP3, AAC, ALAC, FLAC, WAV, AIFF, OGG, Opus, WavPack, APE, Musepack і TTA. Альбом одним файлом із листом .cue ділиться на пісні.‖Formats: MP3, AAC, ALAC, FLAC, WAV, AIFF, OGG, Opus, WavPack, APE, Musepack and TTA. An album in one file with a .cue sheet is split into songs.
Значок перед длительностью песни показывает, откуда она: телефон, Wi-Fi, запись радио, iCloud или внешний диск.‖Значок перед тривалістю пісні показує, звідки вона: телефон, Wi-Fi, запис радіо, iCloud чи зовнішній диск.‖The mark before a song's length shows where it comes from: the phone, Wi-Fi, a radio recording, iCloud or an external drive.
Разделы: песни, альбомы, исполнители, папки. Вверху поиск и сортировка.‖Розділи: пісні, альбоми, виконавці, теки. Угорі пошук і сортування.‖Tabs: songs, albums, artists, folders. Search and sorting are at the top.
Подборки: избранное, без потерь, недавние, часто играют, давно не слушали. Со временем появляются «Утро», «Вечер» и песни месяца.‖Добірки: улюблене, без втрат, нещодавні, часто грають, давно не слухали. З часом з’являються «Ранок», «Вечір» і пісні місяця.‖Collections: favourites, lossless, recent, often played, not heard for long. Morning, Evening and songs of the month appear with time.
«…» у песни: добавить в плейлист, найти обложку, изменить теги и обложку, удалить. Удаление убирает песню только из плеера; запись радио и файл, присланный по Wi-Fi, удаляются совсем.‖«…» у пісні: додати в плейлист, знайти обкладинку, змінити теги й обкладинку, видалити. Видалення прибирає пісню лише з плеєра; запис радіо й файл, надісланий через Wi-Fi, видаляються зовсім.‖"…" next to a song: add to a playlist, find a cover, edit the tags and cover, delete. Deleting takes the song out of the player only; a radio recording or a file sent over Wi-Fi is deleted for good.
Перемешивание и повтор — кнопки по краям. Очередь можно переставлять пальцем.‖Перемішування й повтор — кнопки з країв. Чергу можна переставляти пальцем.‖Shuffle and repeat are the buttons at the sides. The queue can be reordered with a finger.
Настройки → Воспроизведение: музыка сразу при запуске, кроссфейд, песни без пауз, пропуск тишины, скорость, тональность, буфер радио и таймер сна.‖Налаштування → Відтворення: музика одразу під час запуску, кросфейд, пісні без пауз, пропуск тиші, швидкість, тональність, буфер радіо й таймер сну.‖Settings → Playback: music right at launch, crossfade, gapless songs, skipping silence, speed, pitch, the radio buffer and the sleep timer.
Таймер сна выключает музыку через 15–60 минут, в конце песни или в нужное время, звук стихает плавно.‖Таймер сну вимикає музику через 15–60 хвилин, наприкінці пісні або в потрібний час, звук стихає плавно.‖The sleep timer stops the music after 15–60 minutes, at the end of the song or at a set time, fading out gently.
Глобус — каталог станций по странам и жанрам. «Добавить» ставит станции отдельной группой. У добавленного списка в «Добавлено» можно обновить список или убрать станции.‖Глобус — каталог станцій за країнами й жанрами. «Додати» ставить станції окремою групою. У доданого списку в «Додано» можна оновити список або прибрати станції.‖The globe opens the catalog of stations by country and genre. “Add” puts the stations in a group of their own. For an added list, “Added” lets you update it or remove its stations.
«+» добавляет список .m3u или .pls из «Файлов», цепочка — ссылку на поток или на список.‖«+» додає список .m3u або .pls з «Файлів», ланцюжок — посилання на потік чи на список.‖“+” adds an .m3u or .pls list from Files, the chain adds a link to a stream or a list.
«Проверить» узнаёт, какие станции отвечают и в каком они формате. Молчащие можно убрать.‖«Перевірити» дізнається, які станції відповідають і в якому вони форматі. Мовчазні можна прибрати.‖“Check” finds out which stations answer and their format. Silent ones can be removed.
У станции без картинки логотип ищется сам, когда она играет. Можно и вручную: «…» → «Найти логотип».‖Для станції без картинки логотип шукається сам, коли вона грає. Можна й вручну: «…» → «Знайти логотип».‖A station without a picture gets its logo looked up when it plays. You can also do it by hand: “…” → “Find a logo”.
Буфер — сколько секунд звука набирается до начала. Больше буфер — реже обрывы, но станция дольше включается.‖Буфер — скільки секунд звуку набирається до початку. Більший буфер — рідше обриви, але станція довше вмикається.‖The buffer is how many seconds of sound are collected before playing. A bigger buffer means fewer breaks but a slower start.
Обложки и тексты песен с радио включаются в Настройки → Тексты песен.‖Обкладинки й тексти пісень з радіо вмикаються в Налаштування → Тексти пісень.‖Covers and lyrics for the radio are turned on in Settings → Lyrics.
Звук‖Звук‖Sound
Эквалайзер: 10 полос и готовые настройки. «Подбирать по жанру песни» ставит настройку по жанру из тегов.‖Еквалайзер: 10 смуг і готові налаштування. «Добирати за жанром пісні» ставить налаштування за жанром із тегів.‖Equaliser: 10 bands and ready settings. “Follow the song's genre” picks a setting by the genre in the tags.
Наушники: профили AutoEq для 6000 с лишним моделей. Профиль меняется сам вместе с наушниками.‖Навушники: профілі AutoEq для понад 6000 моделей. Профіль змінюється сам разом із навушниками.‖Headphones: AutoEq profiles for over 6,000 models. The profile changes by itself with the headphones.
Обработка звука: бас, высокие, ширина стерео, реверберация, баланс, моно, лимитер. Выравнивание громкости делает песни одинаково громкими и берёт теги ReplayGain, если они есть.‖Обробка звуку: бас, високі, ширина стерео, реверберація, баланс, моно, лімітер. Вирівнювання гучності робить пісні однаково гучними й бере теги ReplayGain, якщо вони є.‖Sound processing: bass, treble, stereo width, reverb, balance, mono, limiter. Loudness levelling makes songs equally loud and uses ReplayGain tags when there are any.
Путь звука и Hi-res: внешний ЦАП переходит на частоту песни, прямой вывод выключает всю обработку.‖Шлях звуку й Hi-res: зовнішній ЦАП переходить на частоту пісні, прямий вивід вимикає всю обробку.‖Sound path and Hi-res: an external DAC follows the song's sample rate, direct output turns all processing off.
«Путь звука» показывает по шагам, что происходит со звуком от файла до наушников.‖«Шлях звуку» показує по кроках, що відбувається зі звуком від файлу до навушників.‖“Sound path” shows step by step what happens to the sound from the file to the headphones.
Тексты и обложки‖Тексти й обкладинки‖Lyrics and covers
Кнопка с облачком показывает текст вместо обложки. Нажатие на строку перематывает песню к ней.‖Кнопка з хмаринкою показує текст замість обкладинки. Натискання на рядок перемотує пісню до нього.‖The speech-bubble button shows the lyrics instead of the cover. Tapping a line seeks the song to it.
Текст берётся из файла, из .lrc рядом с ним, с lrclib.net или вставляется вручную.‖Текст береться з файлу, з .lrc поруч із ним, з lrclib.net або вставляється вручну.‖Lyrics come from the file, from an .lrc next to it, from lrclib.net, or are pasted by hand.
Песням без картинки обложка ищется в iTunes. Это выключается в Настройки → Обложки.‖Пісням без картинки обкладинка шукається в iTunes. Це вимикається в Налаштування → Обкладинки.‖Songs without a picture get a cover from iTunes. This is turned off in Settings → Covers.
Настройки → Будильник: время, дни недели и звонок — стандартный звук или начало выбранной песни.‖Налаштування → Будильник: час, дні тижня і дзвінок — стандартний звук або початок вибраної пісні.‖Settings → Alarm: the time, the days and the ring — the standard sound or the start of a chosen song.
Это системный будильник iPhone: он звонит и в беззвучном режиме. «Слушать» на нём открывает Волну и включает музыку или радиостанцию, звук становится громче понемногу.‖Це системний будильник iPhone: він дзвонить і в беззвучному режимі. «Слухати» на ньому відкриває Волну й вмикає музику або радіостанцію, звук стає гучнішим поступово.‖It is a real iPhone alarm: it rings even in silent mode. “Listen” on it opens Volna and plays music or a radio station that grows louder bit by bit.
Тема, цвет, стекло интерфейса — ползунок прозрачности панелей, на «Выключено» всё как раньше, — вид кнопок — обычные, стекло, матовое или хром — и их прозрачность.‖Тема, колір, скло інтерфейсу — повзунок прозорості панелей, на «Вимкнено» усе як раніше, — вигляд кнопок — звичайні, скло, матове чи хром — і їхня прозорість.‖Theme, colour, glass interface — a slider for the transparency of panels, at “Off” everything is as before — the look of the buttons — classic, glass, frosted or chrome — and their transparency.
Кнопка «Логотипы» внизу списка станций ищет логотипы получше сразу для всех станций, по четыре за раз. «Стоп» её останавливает.‖Кнопка «Логотипи» внизу списку станцій шукає кращі логотипи одразу для всіх станцій, по чотири за раз. «Стоп» її зупиняє.‖The “Logos” button at the bottom of the station list looks for better logos for all stations at once, four at a time. “Stop” stops it.
22 визуализации. Если не касаться телефона, включается заставка на весь экран.‖22 візуалізації. Якщо не торкатися телефона, вмикається заставка на весь екран.‖22 visualisations. If you leave the phone alone, a full-screen saver comes on.
Язык: русский, украинский или английский, отдельно от языка iPhone.‖Мова: російська, українська чи англійська, окремо від мови iPhone.‖Language: Russian, Ukrainian or English, apart from the iPhone's language.
Вне плеера‖Поза плеєром‖Outside the player
Экран блокировки, Пункт управления и кнопки наушников управляют музыкой и радио.‖Екран блокування, Пункт керування й кнопки навушників керують музикою та радіо.‖The lock screen, Control Center and the headphone buttons control music and radio.
Виджет «Сейчас играет» и кнопки Волны для Пункта управления добавляются как у других приложений.‖Віджет «Зараз грає» і кнопки Волни для Пункту керування додаються як в інших застосунків.‖The Now Playing widget and Volna's Control Center buttons are added like those of other apps.
Siri и «Команды»: например, «Включи избранное в Волне». Все фразы — в Настройки → Siri и команды.‖Siri і «Команди»: наприклад, «Включи избранное в Волне». Усі фрази — в Налаштування → Siri та команди.‖Siri and Shortcuts: for example, “Play favourites in Volna”. All the phrases are in Settings → Siri and Shortcuts.
Ваши данные‖Ваші дані‖Your data
Статистика, плейлисты и избранное хранятся на телефоне. Историю прослушиваний Волна отправляет, только если вы подключили ListenBrainz: Настройки → ListenBrainz.‖Статистика, плейлисти й улюблене зберігаються на телефоні. Історію прослуховувань Волна надсилає, лише якщо ви підключили ListenBrainz: Налаштування → ListenBrainz.‖Statistics, playlists and favourites are kept on the phone. Volna sends your listening history only if you connected ListenBrainz: Settings → ListenBrainz.
Настройки → Статистика: что вы слушаете чаще всего и итоги года картинкой, которой можно поделиться.‖Налаштування → Статистика: що ви слухаєте найчастіше й підсумки року картинкою, якою можна поділитися.‖Settings → Statistics: what you listen to most, and the year in review as a picture to share.
Настройки → Резервная копия сохраняет всё, кроме самой музыки и обложек, в один небольшой файл.‖Налаштування → Резервна копія зберігає все, крім самої музики й обкладинок, в один невеликий файл.‖Settings → Backup saves everything except the music itself and the covers in one small file.
Что уходит в интернет, написано в Настройки → О приложении.‖Що надсилається в інтернет, написано в Налаштування → Про застосунок.‖What goes to the internet is written in Settings → About.
Отзывы‖Відгуки‖Feedback
Пишите на volna_player@siteprofree.email или прямо из TestFlight: снимок экрана → «Отправить отзыв».‖Пишіть на volna_player@siteprofree.email або просто з TestFlight: знімок екрана → «Надіслати відгук».‖Write to volna_player@siteprofree.email or straight from TestFlight: take a screenshot → “Send feedback”.
Логотип найден‖Логотип знайдено‖Logo found
Логотип не найден‖Логотип не знайдено‖No logo found
Найти логотип‖Знайти логотип‖Find a logo
Подбирать по жанру песни‖Добирати за жанром пісні‖Follow the song's genre
Жанр берётся из тегов песни: рок, поп, джаз, классика, электроника, хип-хоп, вокал. Песни без жанра и радио играют с вашей настройкой, она вернётся, когда выключите.‖Жанр береться з тегів пісні: рок, поп, джаз, класика, електроніка, хіп-хоп, вокал. Пісні без жанру й радіо грають з вашим налаштуванням, воно повернеться, коли вимкнете.‖The genre comes from the song's tags: rock, pop, jazz, classical, electronic, hip-hop, vocal. Songs without a genre and the radio play with your own setting, which comes back when you turn this off.
У этой песни жанр не записан.‖У цієї пісні жанр не записано.‖This song has no genre written.
Жанр «{}»: своей настройки для него нет.‖Жанр «{}»: окремого налаштування для нього немає.‖Genre “{}”: there is no setting of its own for it.
Жанр «{}» → «{}».‖Жанр «{}» → «{}».‖Genre “{}” → “{}”.
Нижнее меню‖Нижнє меню‖Bottom menu
Песни, радио и настройки остаются всегда. Эквалайзер и текст песни есть и в настройках, громкость меняется кнопками iPhone.‖Пісні, радіо й налаштування лишаються завжди. Еквалайзер і текст пісні є й у налаштуваннях, гучність змінюється кнопками iPhone.‖Songs, radio and settings always stay. The equaliser and lyrics are also in the settings; the iPhone buttons change the volume.
Спокойная‖Спокійна‖Chill & Relax
Христианская‖Християнська‖Christian
Рождество‖Різдво‖Christmas
Лёгкая музыка‖Легка музика‖Easy Listening
Фолк‖Фолк‖Folk
Инструментальная‖Інструментальна‖Instrumental
Детское‖Дитяче‖Kids
Новости‖Новини‖News
Старые хиты‖Старі хіти‖Oldies
Религиозное‖Релігійне‖Religious
Спорт‖Спорт‖Sports
Разговорное‖Розмовне‖Talk
Хиты‖Хіти‖Top 40 & Hits
Музыка мира‖Музика світу‖World Music
Каталог станций‖Каталог станцій‖Station catalog
Страны‖Країни‖Countries
Жанры‖Жанри‖Genres
Поиск жанра…‖Пошук жанру…‖Search genres…
Поиск страны…‖Пошук країни…‖Search countries…
Каталог не открылся. Есть ли интернет?‖Каталог не відкрився. Чи є інтернет?‖The catalog did not open. Is there internet?
Ещё раз‖Ще раз‖Try again
Списки собраны из открытого каталога Radio Browser и обновляются раз в неделю: github.com/AlonDrilich/radio-playlists. Станции принадлежат их владельцам.‖Списки зібрано з відкритого каталогу Radio Browser, вони оновлюються раз на тиждень: github.com/AlonDrilich/radio-playlists. Станції належать їхнім власникам.‖The lists come from the open Radio Browser directory and are rebuilt every week: github.com/AlonDrilich/radio-playlists. Stations belong to their owners.
Обновить список‖Оновити список‖Update the list
Добавлено‖Додано‖Added
Список не скачался. Есть ли интернет?‖Список не завантажився. Чи є інтернет?‖The list did not download. Is there internet?
«{}»: новых станций {}, убрано {}‖«{}»: нових станцій {}, прибрано {}‖“{}”: {} new stations, {} removed
«{}»: добавлено станций {}‖«{}»: додано станцій {}‖“{}”: {} stations added
Радио: буфер‖Радіо: буфер‖Radio: buffer
Столько звука плеер набирает, прежде чем заиграть. Больше буфер: реже прерывается при плохой связи, но станция дольше включается.‖Стільки звуку плеєр набирає, перш ніж заграти. Більший буфер: рідше переривається за поганого зв’язку, але станція довше вмикається.‖The player collects this much sound before it plays. A bigger buffer means fewer breaks on a poor connection, but stations take longer to start.
Связь пропала, подключаюсь снова…‖Зв’язок зник, підключаюся знову…‖Connection lost, connecting again…
На паузе‖На паузі‖Paused
буфер {} с‖буфер {} с‖buffer {} s
Новая станция‖Нова станція‖New station
Изменить станцию‖Змінити станцію‖Edit the station
Ссылка‖Посилання‖Link
Вставить из буфера‖Вставити з буфера‖Paste
Подходит ссылка на поток (MP3, AAC, HLS) или на целый список .m3u или .pls. Название можно не писать.‖Підійде посилання на потік (MP3, AAC, HLS) або на цілий список .m3u чи .pls. Назву можна не писати.‖A link to a stream (MP3, AAC, HLS) or to a whole .m3u or .pls list will do. The name may be left empty.
Открываю ссылку…‖Відкриваю посилання…‖Opening the link…
Станций пока нет. Добавьте список .m3u или .pls из «Файлов» или вставьте ссылку.‖Станцій поки немає. Додайте список .m3u або .pls із «Файлів» чи вставте посилання.‖No stations yet. Add a .m3u or .pls list from Files, or paste a link.
Станций пока нет. Выберите страну или жанр в каталоге, добавьте список .m3u или .pls из «Файлов» или вставьте ссылку.‖Станцій поки немає. Виберіть країну чи жанр у каталозі, додайте список .m3u або .pls з «Файлів» або вставте посилання.‖No stations yet. Pick a country or a genre in the catalog, add an .m3u or .pls list from Files, or paste a link.
Поиск станции…‖Пошук станції…‖Search stations…
станция‖станція‖station
станции‖станції‖stations
станций‖станцій‖stations
Изменить…‖Змінити…‖Edit…
Убрать станции из плеера: {}?‖Прибрати станції з плеєра: {}?‖Remove stations from the player: {}?
Убрать станции‖Прибрати станції‖Remove stations
Список‖Список‖List
Включи радио … в Волне‖Включи радио … в Волне‖Play the radio … in Volna
Такой станции нет‖Такої станції немає‖There is no such station
Станций в плеере пока нет‖Станцій у плеєрі поки немає‖There are no stations in the player yet
Проверить‖Перевірити‖Check
Проверить станции‖Перевірити станції‖Check the stations
не отвечает‖не відповідає‖no answer
Проверить, какие станции отвечают, и узнать их формат: {}? Займёт до {} мин и скачает до {} МБ, лучше по Wi-Fi. Не закрывайте плеер.‖Перевірити, які станції відповідають, і дізнатися їхній формат: {}? Займе до {} хв і завантажить до {} МБ, краще по Wi-Fi. Не закривайте плеєр.‖Check which stations answer and what they send: {}? Takes up to {} min and downloads up to {} MB, better on Wi-Fi. Keep the player open.
Убрать из плеера неответившие станции: {}? Они могли не ответить и из-за вашей сети. Избранные останутся.‖Прибрати з плеєра станції, що не відповіли: {}? Вони могли не відповісти й через вашу мережу. Обрані залишаться.‖Remove the stations that did not answer: {}? Your network may be the reason, too. Favourites stay.
Проверено {} из {}‖Перевірено {} з {}‖Checked {} of {}
Проверка закончена: {} из {}‖Перевірку завершено: {} з {}‖Check finished: {} of {}
Ни одна станция не ответила. Есть ли интернет?‖Жодна станція не відповіла. Чи є інтернет?‖No station answered. Is there internet?
отвечают: {} · молчат: {} · не тот формат: {}‖відповідають: {} · мовчать: {} · не той формат: {}‖answer: {} · silent: {} · wrong format: {}
Стоп‖Стоп‖Stop
Убрать ({})‖Прибрати ({})‖Remove ({})
Убрано станций: {}‖Прибрано станцій: {}‖Stations removed: {}
Наушники‖Навушники‖Headphones
Профиль не выбран‖Профіль не вибрано‖No profile
Сейчас подключено‖Зараз підключено‖Connected now
Профиль включён‖Профіль увімкнено‖Profile is on
Включён прямой вывод, поэтому профиль обойдён.‖Увімкнено прямий вивід, тому профіль не діє.‖Direct output is on, so the profile is bypassed.
С профилем звук тише: он опускает громкость, чтобы не было искажений. Сравнивайте на одинаковой громкости.‖З профілем звук тихіший: він знижує гучність, щоб не було спотворень. Порівнюйте на однаковій гучності.‖With a profile the sound is quieter: it lowers the volume to avoid distortion. Compare at the same loudness.
Убрать с этого устройства‖Прибрати з цього пристрою‖Remove from this device
Профиль не выбран. Найдите свою модель ниже.‖Профіль не вибрано. Знайдіть свою модель нижче.‖No profile yet. Find your model below.
Похоже, это одна из этих моделей:‖Схоже, це одна з цих моделей:‖Looks like one of these models:
Найти модель‖Знайти модель‖Find a model
AirPods, Sony, Sennheiser…‖AirPods, Sony, Sennheiser…‖AirPods, Sony, Sennheiser…
Из файла‖З файлу‖From a file
Свой профиль‖Свій профіль‖Own profile
Мой профиль‖Мій профіль‖My profile
Мои профили‖Мої профілі‖My profiles
Профиль: {}‖Профіль: {}‖Profile: {}
Профиль «{}» добавлен‖Профіль «{}» додано‖Profile “{}” added
Настроить‖Налаштувати‖Adjust
Другие устройства‖Інші пристрої‖Other devices
Плеер сам меняет профиль, когда вы подключаете другие наушники.‖Плеєр сам змінює профіль, коли ви підключаєте інші навушники.‖The player changes the profile by itself when you connect other headphones.
Без профиля‖Без профілю‖No profile
Забыть устройство‖Забути пристрій‖Forget the device
Откуда профили‖Звідки профілі‖Where the profiles come from
Измерения {} моделей из открытого проекта AutoEq (лицензия MIT). Профиль выравнивает звук наушников, поверх него работает обычный эквалайзер.‖Вимірювання {} моделей із відкритого проєкту AutoEq (ліцензія MIT). Профіль вирівнює звук навушників, поверх нього працює звичайний еквалайзер.‖Measurements of {} models from the open AutoEq project (MIT licence). A profile evens out the sound of the headphones, the usual equaliser works on top of it.
Профили наушников: AutoEq, © Jaakko Pasanen, лицензия MIT.‖Профілі навушників: AutoEq, © Jaakko Pasanen, ліцензія MIT.‖Headphone profiles: AutoEq, © Jaakko Pasanen, MIT licence.
В этом файле нет фильтров. Подходит файл ParametricEQ из AutoEq.‖У цьому файлі немає фільтрів. Підійде файл ParametricEQ з AutoEq.‖There are no filters in this file. A ParametricEQ file of AutoEq will do.
фильтр‖фільтр‖filter
фильтра‖фільтри‖filters
фильтров‖фільтрів‖filters
{} Гц‖{} Гц‖{} Hz
Самое громкое место поднято на {}: возможны искажения.‖Найгучніше місце піднято на {}: можливі спотворення.‖The loudest point is raised by {}: distortion is possible.
Убавить предусилитель‖Зменшити передпідсилювач‖Lower the preamp
Добавить фильтр‖Додати фільтр‖Add a filter
Удалить фильтр‖Видалити фільтр‖Remove the filter
Вернуть как было‖Повернути як було‖Undo all
Точный эквалайзер‖Точний еквалайзер‖Precise equaliser
Готово‖Готово‖Done
Вид‖Вид‖Kind
Усиление‖Підсилення‖Gain
Острота (Q)‖Гострота (Q)‖Sharpness (Q)
Низкая полка‖Низька полиця‖Low shelf
Колокол‖Дзвін‖Bell
Высокая полка‖Висока полиця‖High shelf
профиль «{}»‖профіль «{}»‖profile “{}”
разбито по .cue: {}‖розбито за .cue: {}‖cut by .cue: {}
Выберите вместе с .cue сам музыкальный файл или добавьте папку целиком‖Виберіть разом із .cue сам музичний файл або додайте папку цілком‖Pick the music file together with the .cue, or add the whole folder
Дорожка {}‖Доріжка {}‖Track {}
Передача по Wi-Fi‖Передача через Wi-Fi‖Transfer over Wi-Fi
Музыка с компьютера через браузер‖Музика з комп’ютера через браузер‖Music from a computer in a browser
Как это работает‖Як це працює‖How it works
1. Откройте адрес выше в браузере на компьютере: Chrome, Edge, Safari или Firefox.‖1. Відкрийте адресу вище в браузері на комп’ютері: Chrome, Edge, Safari або Firefox.‖1. Open the address above in a browser on the computer: Chrome, Edge, Safari or Firefox.
2. Перетащите в окно браузера файлы или целые папки с музыкой.‖2. Перетягніть у вікно браузера файли або цілі папки з музикою.‖2. Drag files or whole music folders into the browser window.
3. Песни появятся в списке, в разделе «Папки» → «Wi-Fi».‖3. Пісні з’являться у списку, в розділі «Папки» → «Wi-Fi».‖3. The songs appear in the list, under Folders → Wi-Fi.
Приём работает, пока открыт этот экран, телефон при этом не гаснет.‖Приймання працює, поки відкритий цей екран, телефон при цьому не гасне.‖Receiving works while this screen is open, and the phone screen stays on.
Файлы лежат в «Файлах»: «На iPhone» → «Волна» → «Wi-Fi». Если убрать такую песню из плеера, её файл тоже удалится.‖Файли лежать у «Файлах»: «На iPhone» → «Волна» → «Wi-Fi». Якщо прибрати таку пісню з плеєра, її файл теж видалиться.‖The files are in Files: On My iPhone → Volna → Wi-Fi. Removing such a song from the player deletes its file too.
Адрес для браузера‖Адреса для браузера‖Address for the browser
Запускаю приём…‖Запускаю приймання…‖Starting…
Приём не запустился. Закройте этот экран и откройте снова.‖Приймання не запустилося. Закрийте цей екран і відкрийте знову.‖Receiving did not start. Close this screen and open it again.
Нет Wi-Fi‖Немає Wi-Fi‖No Wi-Fi
Подключите телефон к той же сети Wi-Fi, что и компьютер. Адрес появится сам.‖Підключіть телефон до тієї самої мережі Wi-Fi, що й комп’ютер. Адреса з’явиться сама.‖Connect the phone to the same Wi-Fi network as the computer. The address will appear by itself.
Принимаю: {}‖Приймаю: {}‖Receiving: {}
Жду файлы с компьютера‖Чекаю файли з комп’ютера‖Waiting for files from the computer
Телефон и компьютер должны быть в одной сети Wi-Fi.‖Телефон і комп’ютер мають бути в одній мережі Wi-Fi.‖The phone and the computer must be on the same Wi-Fi network.
Принято‖Отримано‖Received
Файлов: {}‖Файлів: {}‖Files: {}
Уже были на телефоне: {}‖Вже були на телефоні: {}‖Already on the phone: {}
Неподходящее имя файла‖Невідповідна назва файлу‖Unsuitable file name
Это не музыка‖Це не музика‖This is not music
на телефоне нет места‖на телефоні немає місця‖no room on the phone
На телефоне нет места‖На телефоні немає місця‖No room on the phone
Не получилось сохранить файл‖Не вдалося зберегти файл‖The file could not be saved
не получилось сохранить‖не вдалося зберегти‖could not be saved
связь оборвалась‖зв’язок обірвався‖the connection broke
Волна: передача музыки‖Волна: передача музики‖Volna: music transfer
Файлы попадут на iPhone и сразу появятся в списке песен.‖Файли потраплять на iPhone і одразу з’являться у списку пісень.‖The files go to the iPhone and appear in the song list right away.
Перетащите сюда файлы или папки с музыкой‖Перетягніть сюди файли або папки з музикою‖Drop music files or folders here
Выбрать файлы‖Вибрати файли‖Choose files
Выбрать папку‖Вибрати папку‖Choose a folder
Не закрывайте на телефоне экран передачи, пока идёт отправка. Телефон и компьютер должны быть в одной сети Wi-Fi.‖Не закривайте на телефоні екран передачі, поки триває надсилання. Телефон і комп’ютер мають бути в одній мережі Wi-Fi.‖Keep the transfer screen open on the phone while sending. The phone and the computer must be on the same Wi-Fi network.
ждёт‖чекає‖waiting
Отправляю: {}‖Надсилаю: {}‖Sending: {}
на телефоне‖на телефоні‖on the phone
уже было‖вже було‖already there
не отправлено‖не надіслано‖not sent
нет связи с телефоном‖немає зв’язку з телефоном‖no connection to the phone
Пропущено, не музыка: {}‖Пропущено, не музика: {}‖Skipped, not music: {}
Уже на телефоне: {}‖Вже на телефоні: {}‖Already on the phone: {}
МБ‖МБ‖MB
ГБ‖ГБ‖GB
Отправка ещё идёт‖Надсилання ще триває‖Still sending
Выше или ниже на полутоны, скорость при этом не меняется. Удобно, чтобы подпевать в своей тональности.‖Вище або нижче на півтони, швидкість при цьому не змінюється. Зручно, щоб підспівувати у своїй тональності.‖Higher or lower in semitones, the speed stays the same. Handy for singing along in your own key.
Двойное нажатие: в избранное‖Подвійне натискання: в обране‖Double tap: favourite
Лёгкая вибрация при нажатиях‖Легка вібрація при натисканнях‖Light vibration on taps
Обычная тональность‖Звичайна тональність‖Normal pitch
Остановлю в конце песни‖Зупиню в кінці пісні‖I will stop at the end of the song
Остановлю через {} минут‖Зупиню через {} хвилин‖I will stop in {} minutes
Отклик‖Відгук‖Feedback
Следующая настройка эквалайзера‖Наступне налаштування еквалайзера‖Next equaliser preset
Таймер сна выключен‖Таймер сну вимкнено‖Sleep timer off
Такой настройки нет‖Такого налаштування немає‖No such preset
Телефон слегка отзывается на кнопки плеера, смахивание обложки и лайк.‖Телефон злегка відгукується на кнопки плеєра, змахування обкладинки та лайк.‖The phone responds lightly to the player buttons, cover swipes and likes.
Тональность‖Тональність‖Pitch
Эквалайзер выключен‖Еквалайзер вимкнено‖Equaliser off
Эквалайзер: ‖Еквалайзер: ‖Equaliser:
обычная‖звичайна‖normal
тональность {}‖тональність {}‖pitch {}
Таймер сна 30 минут в Волне‖Таймер сну 30 хвилин у Волні‖Sleep timer 30 minutes in Volna
Эквалайзер Рок в Волне‖Еквалайзер Рок у Волні‖Equaliser Rock in Volna
Пункт управления‖Пункт керування‖Control Centre
Кнопки «Волны» можно добавить в Пункт управления и на экран блокировки: играть или пауза, следующая песня, эквалайзер, избранное, радио, Shazam на радио. Откройте Пункт управления, нажмите «+», затем «Добавить элемент» и найдите «Волна».‖Кнопки «Волни» можна додати в Пункт керування та на екран блокування: грати або пауза, наступна пісня, еквалайзер, улюблене, радіо, Shazam на радіо. Відкрийте Пункт керування, натисніть «+», потім «Додати елемент» і знайдіть «Волна».‖Volna buttons can be added to Control Centre and the Lock Screen: play or pause, next song, equaliser, favourites, radio, Shazam on the radio. Open Control Centre, tap «+», then Add a Control, and look for Volna.
Включить‖Увімкнути‖Turn on
Волна может найти текст и обложку песни, которая сейчас играет на радио.‖Волна може знайти текст і обкладинку пісні, що зараз грає на радіо.‖Volna can find the lyrics and the cover of the song playing on the radio now.
Обложки и тексты для радио‖Обкладинки й тексти для радіо‖Covers and lyrics for the radio
Станция не сообщает, какая песня сейчас играет.‖Станція не повідомляє, яка пісня зараз грає.‖The station does not say which song is playing.
Текста для этой песни не нашлось.‖Тексту для цієї пісні не знайшлося.‖No lyrics found for this song.
 из копии пока не найдены в плеере. Когда вы их добавите, Волна вернёт им избранное, плейлисты, тексты и исправленные названия.‖ з копії поки не знайдено в плеєрі. Коли ви їх додасте, Волна поверне їм обране, плейлисти, тексти та виправлені назви.‖ from the backup are not in the player yet. When you add them, Volna gives them back their favourites, playlists, lyrics and corrected names.
Больше не ждать‖Більше не чекати‖Stop waiting
В копию попадают настройки, эквалайзер, профили наушников, радиостанции, распознанные песни, статистика, избранное, плейлисты, исправленные названия и тексты песен. Самой музыки и обложек в ней нет, поэтому файл маленький.‖До копії потрапляють налаштування, еквалайзер, профілі навушників, радіостанції, розпізнані пісні, статистика, обране, плейлисти, виправлені назви та тексти пісень. Самої музики й обкладинок у ній немає, тому файл маленький.‖The backup holds the settings, the equaliser, headphone profiles, radio stations, recognised songs, statistics, favourites, playlists, corrected names and lyrics. The music itself and the covers are not in it, so the file is small.
Волна, копия‖Волна, копія‖Volna backup
Восстановить‖Відновити‖Restore
Восстановить из копии‖Відновити з копії‖Restore from a backup
Восстановить из копии?‖Відновити з копії?‖Restore from the backup?
Восстановление‖Відновлення‖Restoring
Всё, кроме музыки и обложек‖Усе, крім музики й обкладинок‖Everything but the music and covers
Выберите файл копии. Настройки, станции, профили наушников и статистика заменятся теми, что в копии. Избранное, плейлисты и распознанные песни добавятся к нынешним.‖Виберіть файл копії. Налаштування, станції, профілі навушників і статистика заміняться тими, що в копії. Обране, плейлисти та розпізнані пісні додадуться до теперішніх.‖Pick the backup file. The settings, stations, headphone profiles and statistics are replaced with those in the backup. Favourites, playlists and recognised songs are added to the ones you have.
Ждут своих файлов‖Чекають на свої файли‖Waiting for their files
Ждут своих файлов: ‖Чекають на свої файли: ‖Waiting for their files: 
Копия восстановлена‖Копію відновлено‖Backup restored
Копия восстановлена. Узнано песен: {} из {}‖Копію відновлено. Упізнано пісень: {} з {}‖Backup restored. Songs recognised: {} of {}
Копия от {}.‖Копія від {}.‖Backup of {}.
Копия сохранена‖Копію збережено‖Backup saved
Лучше всего положить файл в iCloud Drive: тогда он не пропадёт вместе с телефоном.‖Найкраще покласти файл в iCloud Drive: тоді він не зникне разом із телефоном.‖iCloud Drive is the best place for the file: then it is not lost with the phone.
На новом телефоне сначала добавьте музыку, потом восстановите копию. Можно и наоборот: Волна узнает песни, когда вы их добавите.‖На новому телефоні спершу додайте музику, потім відновіть копію. Можна й навпаки: Волна впізнає пісні, коли ви їх додасте.‖On a new phone add the music first, then restore the backup. The other way round works too: Volna recognises the songs when you add them.
Настройки, станции, профили наушников и статистика будут заменены.‖Налаштування, станції, профілі навушників і статистику буде замінено.‖The settings, stations, headphone profiles and statistics will be replaced.
Не удалось сохранить копию‖Не вдалося зберегти копію‖Could not save the backup
Резервная копия‖Резервна копія‖Backup
Сохранить копию‖Зберегти копію‖Save a backup
Это не файл копии Волны‖Це не файл копії Волни‖This is not a Volna backup file
не удалось разобрать файл OGG‖не вдалося розібрати файл OGG‖could not read the OGG file
Повтор отрезка выключен‖Повтор відрізка вимкнено‖Loop off
Начало отрезка: {}. Нажмите ещё раз в конце‖Початок відрізка: {}. Натисніть ще раз у кінці‖Loop start: {}. Tap again at the end
Отрезок слишком короткий, нужна хотя бы секунда‖Відрізок закороткий, потрібна хоча б секунда‖Too short, at least one second is needed
Повтор отрезка {}–{}‖Повтор відрізка {}–{}‖Looping {}–{}
Повтор отрезка‖Повтор відрізка‖A-B loop
включён‖увімкнено‖on
начало отмечено, нажмите в конце‖початок позначено, натисніть у кінці‖start marked, tap at the end
Утро‖Ранок‖Morning
День‖День‖Day
Вечер‖Вечір‖Evening
Ночь‖Ніч‖Night
Здесь появятся песни, которые вы чаще всего слушаете в этом месяце.‖Тут з'являться пісні, які ви найчастіше слухаєте цього місяця.‖The songs you play most this month will appear here.
Здесь появятся песни, которые вы обычно слушаете в это время суток.‖Тут з'являться пісні, які ви зазвичай слухаєте в цю пору доби.‖The songs you usually play at this time of day will appear here.
Пропускать тишину в начале и в конце‖Пропускати тишу на початку й у кінці‖Skip silence at the start and the end
Если в начале или в конце песни есть тишина дольше пары десятых секунды, она не играет, и следующая песня начинается сразу. Тишина находится вместе с волной песни, обычно заранее, но если включить новую песню вручную, может сработать только со второго раза.‖Якщо на початку або в кінці пісні є тиша довша за кілька десятих секунди, вона не грає, і наступна пісня починається одразу. Тиша знаходиться разом із хвилею пісні, зазвичай заздалегідь, але якщо увімкнути нову пісню вручну, може спрацювати лише з другого разу.‖If a song has more than a few tenths of a second of silence at the start or the end, it is not played and the next song starts at once. The silence is found together with the waveform, usually in advance, but when you start a new song yourself it may work only from the second play.
AirPlay и другие колонки‖AirPlay та інші колонки‖AirPlay and other speakers
Искать текст сам‖Шукати текст самостійно‖Find lyrics by itself
Когда начинается песня без текста, Волна один раз спрашивает о ней lrclib.net и сохраняет найденное. Отправляются название, исполнитель и длительность. По умолчанию выключено.‖Коли починається пісня без тексту, Волна один раз питає про неї lrclib.net і зберігає знайдене. Надсилаються назва, виконавець і тривалість. Типово вимкнено.‖When a song without lyrics starts, Volna asks lrclib.net about it once and keeps what it finds. The title, artist and length are sent. Off by default.
Моно‖Моно‖Mono
Оба наушника играют одно и то же: удобно с одним наушником или когда одно ухо слышит хуже.‖Обидва навушники грають одне й те саме: зручно з одним навушником або коли одне вухо чує гірше.‖Both earphones play the same: handy with one earphone or when one ear hears less.
Поиск‖Пошук‖Search
Добавь в избранное в Волне‖Додай в обране у Волні‖Add to favourites in Volna
Одинаковых песен не нашлось.‖Однакових пісень не знайшлося.‖No identical songs found.
Отмечена копия, которая останется. Волна выбрала лучшую: без потерь, с большим битрейтом. Можно отметить другую.‖Позначено копію, яка залишиться. Волна вибрала найкращу: без втрат, з більшим бітрейтом. Можна позначити іншу.‖The marked copy stays. Volna picked the best one: lossless, with a higher bitrate. You can mark another.
Дубликаты‖Дублікати‖Duplicates
Убрать лишние‖Прибрати зайві‖Remove extra copies
Убрать из плеера: ‖Прибрати з плеєра: ‖Remove from the player: 
Файлы останутся в «Файлах» (кроме записей радио и присланных по Wi-Fi). Лайки, плейлисты и статистика лишних копий перейдут к оставленной.‖Файли залишаться у «Файлах» (крім записів радіо та надісланих по Wi-Fi). Лайки, плейлисти та статистика зайвих копій перейдуть до залишеної.‖The files stay in Files (except radio recordings and those sent over Wi-Fi). Likes, playlists and statistics of the extra copies go to the one that stays.
Одинаковых песен нет.‖Однакових пісень немає.‖No identical songs.
Лишних копий: {}.‖Зайвих копій: {}.‖Extra copies: {}.
Найти дубликаты‖Знайти дублікати‖Find duplicates
Одинаковые — это те же исполнитель, название и длина. Волна предложит оставить лучшую копию, лишние уберёт из плеера, а их лайки, плейлисты и статистику передаст оставленной.‖Однакові — це ті самі виконавець, назва й тривалість. Волна запропонує залишити найкращу копію, зайві прибере з плеєра, а їхні лайки, плейлисти та статистику передасть залишеній.‖Identical means the same artist, title and length. Volna offers to keep the best copy, removes the extra ones from the player and gives their likes, playlists and statistics to the one that stays.
В дорогу‖У дорогу‖On the road
Кнопки плеера‖Кнопки плеєра‖Player buttons
Обычные‖Звичайні‖Standard
Стекло‖Скло‖Glass
Матовое‖Матове‖Frosted
Хром‖Хром‖Chrome
Прозрачность‖Прозорість‖Transparency
Если в настройках iPhone включено «Понижение прозрачности», кнопки становятся непрозрачными.‖Якщо в налаштуваннях iPhone увімкнено «Зменшення прозорості», кнопки стають непрозорими.‖If Reduce Transparency is on in the iPhone settings, the buttons become solid.
Будильник‖Будильник‖Alarm
Разрешите Волне будильники: Настройки iPhone → Приложения → Волна.‖Дозвольте Волні будильники: Параметри iPhone → Програми → Волна.‖Allow alarms for Volna: iPhone Settings → Apps → Volna.
Доброе утро‖Доброго ранку‖Good morning
Слушать‖Слухати‖Listen
Не удалось поставить будильник‖Не вдалося поставити будильник‖Could not set the alarm
Остановить в‖Зупинити о‖Stop at
Поставить‖Поставити‖Set
Таймер сна: остановлю в {}‖Таймер сну: зупиню о {}‖Sleep timer: stopping at {}
один раз‖один раз‖once
по будням‖у будні‖on weekdays
по выходным‖у вихідні‖at weekends
каждый день‖щодня‖every day
Будить в это время‖Будити в цей час‖Wake me at this time
Время‖Час‖Time
Дни не выбраны: будильник прозвонит один раз.‖Дні не вибрано: будильник продзвенить один раз.‖No days chosen: the alarm rings once.
Звонит как будильник iPhone: и в беззвучном режиме, и в «Не беспокоить».‖Дзвонить як будильник iPhone: і в беззвучному режимі, і в «Не турбувати».‖Rings like the iPhone alarm: in silent mode and in Do Not Disturb too.
Звонок‖Дзвінок‖Sound
Стандартный звук‖Стандартний звук‖Standard sound
Песня, что играет сейчас‖Пісня, що грає зараз‖The song playing now
Звучат первые 30 секунд песни. Чтобы выбрать другую, включите её и вернитесь сюда.‖Звучать перші 30 секунд пісні. Щоб вибрати іншу, увімкніть її та поверніться сюди.‖The first 30 seconds of the song ring. To choose another, play it and come back here.
После «Слушать»‖Після «Слухати»‖After Listen
Песня будильника‖Пісня будильника‖The alarm song
Вся музыка вперемешку‖Уся музика впереміш‖All music shuffled
Сразу громко‖Одразу гучно‖Loud at once
3 минуты‖3 хвилини‖3 minutes
Нажмите «Слушать» на будильнике: Волна откроется и включит то, что выбрано здесь. Если не выбрано «Сразу громко», громкость будет нарастать плавно.‖Натисніть «Слухати» на будильнику: Волна відкриється й увімкне те, що вибрано тут. Якщо не вибрано «Одразу гучно», гучність наростатиме плавно.‖Tap Listen on the alarm: Volna opens and plays what is chosen here. Unless “Loud at once” is chosen, it grows louder bit by bit.
Музыка без звонка‖Музика без дзвінка‖Music without an alarm
Чтобы музыка включалась сама: приложение «Команды» → «Автоматизация» → «Время суток» → «Запускать сразу» → действие Волны «Разбудить музыкой».‖Щоб музика вмикалася сама: програма «Команди» → «Автоматизація» → «Час доби» → «Запускати одразу» → дія Волни «Розбудити музикою».‖For music to start by itself: the Shortcuts app → Automation → Time of Day → Run Immediately → the Volna action Wake me with music.
Итоги года‖Підсумки року‖Year in review
Итоги {}‖Підсумки {}‖{} in review
Песни года‖Пісні року‖Songs of the year
Исполнитель года‖Виконавець року‖Artist of the year
Лучший месяц‖Найкращий місяць‖Top month
Любимое время‖Улюблений час‖Favourite time
Станция года‖Станція року‖Station of the year
Разных песен‖Різних пісень‖Different songs
час музыки‖година музики‖hour of music
часа музыки‖години музики‖hours of music
часов музыки‖годин музики‖hours of music
{} · песни, исполнитель и месяц года — картинкой для сторис‖{} · пісні, виконавець і місяць року — картинкою для сторіс‖{} · the songs, the artist and the month of the year, as a picture for stories
Итоги года в Статистике: сколько часов музыки, пять песен года, исполнитель, лучший месяц и любимая станция — одной картинкой для сторис и мессенджеров.‖Підсумки року в Статистиці: скільки годин музики, п’ять пісень року, виконавець, найкращий місяць і улюблена станція — однією картинкою для сторіс і месенджерів.‖Year in review in Statistics: the hours of music, the five songs of the year, the artist, the top month and the favourite station, in one picture for stories and messengers.
Записи радио‖Записи радіо‖Radio recordings
записана с радио‖записана з радіо‖recorded from the radio
Кнопка записи радио теперь рядом с Shazam и сердечком, в том же виде. Пока идёт запись, она мигает красным, а время записи видно под надписью «Прямой эфир».‖Кнопка запису радіо тепер поруч із Shazam і сердечком, у тому ж вигляді. Поки йде запис, вона блимає червоним, а час запису видно під написом «Прямий ефір».‖The radio record button now sits next to Shazam and the heart, in the same look. While recording it pulses red, and the recording time shows under «Live».
Остановить запись‖Зупинити запис‖Stop recording
Кнопка записи радио рядом с Shazam‖Кнопка запису радіо поруч із Shazam‖Radio record button next to Shazam
Кнопку записи можно убрать: Настройки → Оформление.‖Кнопку запису можна прибрати: Налаштування → Оформлення.‖The record button can be hidden: Settings → Appearance.
После восстановления из копии добавленные песни сразу получают свои плейлисты, избранное и исправленные названия.‖Після відновлення з копії додані пісні одразу отримують свої плейлисти, обране й виправлені назви.‖After restoring a backup, newly added songs get their playlists, favourites and edited titles right away.
Если файл не открылся, пауза или выбор другой песни больше не перебиваются переходом к следующей.‖Якщо файл не відкрився, пауза чи вибір іншої пісні більше не перебиваються переходом до наступної.‖When a file fails to open, a pause or another song you pick is no longer overridden by a skip to the next one.
Запись радио: песня появляется в списке только когда файл дописан, а недописанные куски после закрытия приложения удаляются при запуске.‖Запис радіо: пісня з’являється у списку лише коли файл дописано, а недописані шматки після закриття застосунку видаляються під час запуску.‖Radio recording: a song shows up in the list only once its file is finished, and pieces left unfinished when the app was closed are removed at launch.
Записать эфир‖Записати ефір‖Record the broadcast
Запись остановлена. Песни — в «Папках» → «Записи радио»‖Запис зупинено. Пісні — у «Папках» → «Записи радіо»‖Recording stopped. The songs are in Folders → Radio recordings
Пишу эфир: каждая песня — отдельным файлом‖Пишу ефір: кожна пісня — окремим файлом‖Recording the broadcast: every song into a file of its own
Запись остановлена: не удалось записать файл‖Запис зупинено: не вдалося записати файл‖Recording stopped: the file could not be written
Не удалось сохранить запись радио‖Не вдалося зберегти запис радіо‖Could not save the radio recording
Запись радио: кнопка «запись» под надписью «Прямой эфир». Каждая песня ложится отдельным файлом с названием от станции или от Shazam, записи появляются в Папках → «Записи радио» и в «Файлах» → «Волна» → Radio.‖Запис радіо: кнопка «запис» під написом «Прямий ефір». Кожна пісня лягає окремим файлом із назвою від станції або від Shazam, записи з’являються в Папках → «Записи радіо» і у «Файлах» → «Волна» → Radio.‖Radio recording: the “record” button under “Live”. Every song goes into a file of its own, named by the station or by Shazam; the recordings appear in Folders → Radio recordings and in Files → Volna → Radio.
Таймер сна: до конца песни‖Таймер сну: до кінця пісні‖Sleep timer: to the end of the song
запись эфира‖запис ефіру‖recording
Идёт запись‖Іде запис‖Recording
Если удалить запись радио или песню, присланную по Wi-Fi, через «Файлы», она пропадает и из списка песен.‖Якщо видалити запис радіо або пісню, надіслану через Wi-Fi, у «Файлах», вона зникає і зі списку пісень.‖A radio recording or a song sent over Wi-Fi deleted in the Files app now disappears from the song list too.
Оценить Волну в App Store‖Оцінити Волну в App Store‖Rate Volna in the App Store
Изредка Волна просит оценить её в App Store: только после нескольких дней с музыкой и не чаще раза за версию. Оценить можно и самому: Настройки → О приложении.‖Зрідка Волна просить оцінити її в App Store: лише після кількох днів із музикою і не частіше разу за версію. Оцінити можна й самому: Налаштування → Про застосунок.‖Now and then Volna asks you to rate it in the App Store: only after several days of music and no more than once per version. You can also rate it yourself: Settings → About.
Если папку записей радио или Wi-Fi не удалось прочитать, песни из неё больше не пропадают из списка. А если удалить всю папку в «Файлах», её песни уходят из списка.‖Якщо папку записів радіо або Wi-Fi не вдалося прочитати, пісні з неї більше не зникають зі списку. А якщо видалити всю папку у «Файлах», її пісні зникають зі списку.‖If the radio recordings or Wi-Fi folder cannot be read, its songs no longer vanish from the list. Deleting the whole folder in Files removes its songs from the list.
Что сейчас играет?‖Що зараз грає?‖What’s playing now?
Что только что играло?‖Що щойно грало?‖What was just playing?
Что только что играло‖Що щойно грало‖Just played
Пока нечего искать: эфир идёт меньше десяти секунд‖Поки нічого шукати: ефір триває менше десяти секунд‖Nothing to look for yet: the station has played for less than ten seconds
Не удалось узнать песни последних полутора минут‖Не вдалося впізнати пісні останніх півтори хвилини‖Couldn’t recognise the songs of the last minute and a half
сейчас‖зараз‖now
{} с назад‖{} с тому‖{} s ago
≈ {} мин назад‖≈ {} хв тому‖≈ {} min ago
Названия прислала сама станция. Нажатие открывает песню в Apple Music.‖Назви надіслала сама станція. Натискання відкриває пісню в Apple Music.‖The station itself sent these titles. A tap opens the song in Apple Music.
Shazam послушал последние полторы минуты эфира, которые Волна держит в памяти. Песни добавлены в «Распознанные песни».‖Shazam послухав останні півтори хвилини ефіру, які Волна тримає в пам’яті. Пісні додано до «Розпізнаних пісень».‖Shazam listened to the last minute and a half of the broadcast that Volna keeps in memory. The songs were added to Recognised songs.
Долгое нажатие на значок Shazam → «Что только что играло?»: песни последних минут. Если станция называет песни, показываются её названия, иначе Shazam слушает последние полторы минуты эфира, которые Волна держит в памяти (на диск ничего не пишется).‖Довге натискання на значок Shazam → «Що щойно грало?»: пісні останніх хвилин. Якщо станція називає пісні, показуються її назви, інакше Shazam слухає останні півтори хвилини ефіру, які Волна тримає в пам’яті (на диск нічого не пишеться).‖Long-press the Shazam icon → “What was just playing?”: the songs of the last minutes. If the station names its songs, its titles are shown; otherwise Shazam listens to the last minute and a half of the broadcast that Volna keeps in memory (nothing is written to disk).
«Что только что играло?» на радио: долгое нажатие на значок Shazam. Песня уже закончилась, а Волна всё равно её узнает: по названиям от станции или Shazam по последним полутора минутам эфира в памяти.‖«Що щойно грало?» на радіо: довге натискання на значок Shazam. Пісня вже скінчилася, а Волна все одно її впізнає: за назвами від станції або Shazam за останніми півтора хвилинами ефіру в пам’яті.‖“What was just playing?” on the radio: long-press the Shazam icon. The song is already over, yet Volna still finds it: by the station’s titles, or with Shazam on the last minute and a half of the broadcast kept in memory.
в эфире «{}»‖в ефірі «{}»‖on «{}»
Кнопка «Поделиться» теперь есть и на радио: карточка с песней в эфире и названием станции.‖Кнопка «Поділитися» тепер є і на радіо: картка з піснею в ефірі та назвою станції.‖The Share button is now on the radio too: a card with the song on the air and the station’s name.
При запуске‖Під час запуску‖At launch
Сразу играть то, что играло до закрытия‖Одразу грати те, що грало до закриття‖Play what was on before closing
Волна откроется и продолжит песню с того же места или включит ту же станцию.‖Волна відкриється й продовжить пісню з того самого місця або увімкне ту саму станцію.‖Volna opens and goes on with the song from the same place, or turns on the same station.
Кнопки «Песни» и «Радио» внизу переключают звук: «Радио» включает последнюю станцию, «Песни» продолжают песню с того же места. Второе нажатие открывает список.‖Кнопки «Пісні» та «Радіо» внизу перемикають звук: «Радіо» вмикає останню станцію, «Пісні» продовжують пісню з того самого місця. Друге натискання відкриває список.‖The Songs and Radio buttons at the bottom switch the sound: Radio turns on the last station, Songs go on with the song from the same place. A second tap opens the list.
Новая настройка: сразу играть при запуске то, что играло до закрытия (Настройки → Воспроизведение).‖Нове налаштування: одразу грати під час запуску те, що грало до закриття (Налаштування → Відтворення).‖New setting: play at launch what was on before closing (Settings → Playback).
Кнопка «Shazam на радио» для Пункта управления и заблокированного экрана: распознаёт песню в эфире, не открывая Волну. Её название появится в плеере на заблокированном экране.‖Кнопка «Shazam на радіо» для Пункту керування й заблокованого екрана: розпізнає пісню в ефірі, не відкриваючи Волну. Її назва з’явиться в плеєрі на заблокованому екрані.‖A “Shazam on the radio” button for Control Centre and the Lock Screen: it recognises the song on the air without opening Volna. Its name then shows in the player on the Lock Screen.
Кнопка «Shazam на радио» ставится в Пункт управления или на заблокированный экран вместо фонарика и камеры: долгое нажатие на экран блокировки → «Настроить». Песня распознаётся без открытия Волны, её название появится в плеере на экране блокировки.‖Кнопка «Shazam на радіо» ставиться в Пункт керування або на заблокований екран замість ліхтарика й камери: довге натискання на екран блокування → «Налаштувати». Пісня розпізнається без відкриття Волни, її назва з’явиться в плеєрі на екрані блокування.‖The “Shazam on the radio” button goes into Control Centre or onto the Lock Screen in place of the torch and camera: long-press the Lock Screen → Customise. The song is recognised without opening Volna, and its name shows in the player on the Lock Screen.
Меню долгого нажатия на значок Shazam больше не мигает в такт музыке.‖Меню довгого натискання на значок Shazam більше не блимає в такт музиці.‖The long-press menu of the Shazam icon no longer blinks with the music.
Радио бережнее к батарее: экран обновляется только когда меняется целая секунда буфера, а не с каждым куском звука.‖Радіо ощадливіше до батареї: екран оновлюється лише тоді, коли змінюється ціла секунда буфера, а не з кожним шматком звуку.‖The radio is easier on the battery: the screen updates only when the buffer changes by a whole second, not with every piece of sound.
Меню долгого нажатия на Shazam теперь своё, с плотным фоном: системное «стеклянное» меню подстраивало яркость текста под визуализацию и мигало в такт музыке.‖Меню довгого натискання на Shazam тепер своє, зі щільним тлом: системне «скляне» меню підлаштовувало яскравість тексту під візуалізацію і блимало в такт музиці.‖The Shazam long-press menu is now Volna's own, with a solid background: the system glass menu tuned its text to the visualisation and blinked with the music.
Нижнее меню без чисел: значки с количеством песен на кнопках «Песни» и «Очередь» убраны, все кнопки теперь одинаковые.‖Нижнє меню без чисел: значки з кількістю пісень на кнопках «Пісні» та «Черга» прибрано, усі кнопки тепер однакові.‖The bottom menu without numbers: the song counts on the Songs and Queue buttons are gone, all buttons now look alike.
«Что уходит в интернет» в Настройки → О приложении дополнено: теперь там есть Shazam, ListenBrainz, фото исполнителей и обложки для радио.‖«Що йде в інтернет» у Налаштування → Про застосунок доповнено: тепер там є Shazam, ListenBrainz, фото виконавців і обкладинки для радіо.‖“What goes online” in Settings → About is now complete: it includes Shazam, ListenBrainz, artist photos and covers for the radio.
Проверены подсказки, справка и вопросы перед удалением: исправлены неточности, в справку добавлены запись радио, поиск дубликатов и итоги года.‖Перевірено підказки, довідку й запитання перед видаленням: виправлено неточності, до довідки додано запис радіо, пошук дублікатів і підсумки року.‖Hints, Help and the questions before deleting have been checked: inaccuracies are fixed, and Help now covers radio recording, finding duplicates and the year in review.
«Путь звука» теперь показывает и тональность, и моно, а точка у настроек загорается и от кроссфида.‖«Шлях звуку» тепер показує і тональність, і моно, а крапка біля налаштувань загоряється й від кросфіду.‖“Sound path” now shows pitch and mono too, and the dot at Settings also lights up for crossfeed.
Таймер сна: если выключить его, пока звук уже затихает, музыка продолжится. А если время вышло на паузе, следующее включение больше не обрывается.‖Таймер сну: якщо вимкнути його, поки звук уже стихає, музика продовжиться. А якщо час вийшов на паузі, наступне ввімкнення більше не обривається.‖Sleep timer: if you turn it off while the sound is already fading, the music goes on. And if the time ran out while paused, the next start is no longer cut short.
Повтор одной песни с плавным переходом или без «Без пауз» теперь считается в статистике каждый раз.‖Повтор однієї пісні з плавним переходом або без «Без пауз» тепер рахується у статистиці щоразу.‖Repeating one song with crossfade on or gapless off now counts in the statistics every time.
Меньше памяти и работы для батареи: визуализация больше не накапливает память, библиотека записывает только то, что изменилось, а файлы удалённых записей радио и песен из Wi-Fi сразу освобождают место.‖Менше пам'яті та роботи для батареї: візуалізація більше не накопичує пам'ять, бібліотека записує лише те, що змінилося, а файли видалених записів радіо й пісень із Wi-Fi одразу звільняють місце.‖Less memory and battery: the visualisation no longer piles up memory, the library writes only what has changed, and the files of deleted radio recordings and Wi-Fi songs free their room at once.
Меню Shazam нарисовано заново: углы и хвостик к кнопке теперь залиты тем же фоном, что и само меню, и в вертикальной, и в горизонтальной ориентации.‖Меню Shazam намальовано заново: кути й хвостик до кнопки тепер залиті тим самим фоном, що й саме меню, і у вертикальній, і в горизонтальній орієнтації.‖The Shazam menu is redrawn: its corners and the little arrow to the button now share the menu's own background, in portrait and in landscape.
Время записи эфира теперь по центру, с надписью «Идёт запись».‖Час запису ефіру тепер по центру, з написом «Іде запис».‖The recording time now sits in the middle, with the words “Recording”.
Запись эфира‖Запис ефіру‖Recording the broadcast
Таймер сна и запись радио — на экране блокировки и в Dynamic Island: видно, сколько осталось до остановки музыки и сколько уже записано.‖Таймер сну і запис радіо — на екрані блокування та в Dynamic Island: видно, скільки лишилося до зупинки музики і скільки вже записано.‖The sleep timer and the radio recording on the lock screen and in the Dynamic Island: how long until the music stops and how much is recorded.
Подключено: {}‖Підключено: {}‖Connected: {}
История прослушиваний, выключено‖Історія прослуховувань, вимкнено‖Listening history, off
ListenBrainz — открытый сервис MusicBrainz: собирает историю прослушиваний, показывает статистику и советует новую музыку. Когда песня прослушана наполовину или четыре минуты, Волна отправляет туда исполнителя, название, альбом и длительность. Радио не отправляется. По умолчанию выключено.‖ListenBrainz — відкритий сервіс MusicBrainz: збирає історію прослуховувань, показує статистику й радить нову музику. Коли пісню прослухано наполовину або чотири хвилини, Волна надсилає туди виконавця, назву, альбом і тривалість. Радіо не надсилається. Типово вимкнено.‖ListenBrainz is the open service of MusicBrainz: it keeps your listening history, shows statistics and suggests new music. When a song has played for half its length or four minutes, Volna sends its artist, title, album and length. The radio is not sent. Off by default.
Подключено‖Підключено‖Connected
Отправлено: {}‖Надіслано: {}‖Sent: {}
Отправлено: {} · ждут интернета: {}‖Надіслано: {} · чекають на інтернет: {}‖Sent: {} · waiting for the internet: {}
Открыть профиль‖Відкрити профіль‖Open the profile
Отключить‖Відключити‖Disconnect
Подключение‖Підключення‖Connecting
Войдите на listenbrainz.org (подойдёт аккаунт MusicBrainz), откройте «Settings», скопируйте User token и вставьте его сюда. Токен хранится в связке ключей iPhone и не попадает в резервную копию.‖Увійдіть на listenbrainz.org (підійде акаунт MusicBrainz), відкрийте «Settings», скопіюйте User token і вставте його сюди. Токен зберігається у зв’язці ключів iPhone і не потрапляє в резервну копію.‖Sign in at listenbrainz.org (a MusicBrainz account will do), open Settings, copy the User token and paste it here. The token is kept in the iPhone keychain and does not go into the backup.
Открыть listenbrainz.org‖Відкрити listenbrainz.org‖Open listenbrainz.org
Токен‖Токен‖Token
Подключить‖Підключити‖Connect
ListenBrainz подключён‖ListenBrainz підключено‖ListenBrainz connected
Нет связи с ListenBrainz. Проверьте интернет‖Немає зв’язку з ListenBrainz. Перевірте інтернет‖No connection to ListenBrainz. Check the internet
ListenBrainz не принял токен. Скопируйте его ещё раз‖ListenBrainz не прийняв токен. Скопіюйте його ще раз‖ListenBrainz did not take the token. Copy it once more
ListenBrainz: Волна может отправлять историю прослушиваний на listenbrainz.org — Настройки → Музыка → ListenBrainz. По умолчанию выключено, радио не отправляется.‖ListenBrainz: Волна може надсилати історію прослуховувань на listenbrainz.org — Налаштування → Музика → ListenBrainz. Типово вимкнено, радіо не надсилається.‖ListenBrainz: Volna can send your listening history to listenbrainz.org — Settings → Music → ListenBrainz. Off by default, the radio is not sent.
Будильник может разбудить радио: Будильник → «После „Слушать“» → станция, которая играет сейчас, или одна из избранных. Громкость растёт плавно, как с музыкой.‖Будильник може розбудити радіо: Будильник → «Після „Слухати“» → станція, що грає зараз, або одна з обраних. Гучність зростає плавно, як із музикою.‖The alarm can wake you with the radio: Alarm → After “Listen” → the station playing now or one of the favourites. The volume grows slowly, as with music.
"""#
}
