import SwiftUI

/// What changed in each version, newest first. Add a block here with every release.
enum WhatsNew {
    struct Release {
        let version: String
        let items: [String]
    }

    static var releases: [Release] {
        [
            Release(version: "0.22.3", items: [
                tr("Статистика радио: сколько времени вы слушали каждую станцию. Время радио входит и в общее время, и в график недели."),
                tr("В настройках появился раздел «Что нового»."),
                tr("Справка стоит рядом с разделом «О приложении»."),
            ]),
            Release(version: "0.22.2", items: [
                tr("Открытое меню «…» в списке радио больше не мерцает, пока играет станция."),
            ]),
            Release(version: "0.22.1", items: [
                tr("CarPlay: если при подключении что-то играет, сразу открывается экран «Сейчас играет»."),
                tr("Логотипы станций: поиск берёт самую чёткую картинку, а в меню станции есть пункт «Найти логотип получше»."),
            ]),
            Release(version: "0.22.0", items: [
                tr("Высокие частоты, ширина стерео и реверберация с готовыми помещениями."),
                tr("Новые форматы без конвертации: APE, WavPack, Musepack и TTA."),
                tr("Фото исполнителей на вкладке «Исполнители» (можно выключить в настройках)."),
                tr("Кнопки очереди закреплены вверху и не прокручиваются вместе со списком."),
            ]),
            Release(version: "0.21.0", items: [
                tr("Импорт плейлистов .m3u, .m3u8, .pls, .wpl и .xspf."),
                tr("Теги ReplayGain: громкость из файла по треку или по альбому."),
                tr("Альбом, исполнителя или плейлист можно поставить в очередь следующим или в конец."),
                tr("Редактор тегов: номер трека, жанр и своя обложка из фото."),
            ]),
            Release(version: "0.20.0", items: [
                tr("CarPlay: песни, плейлисты и радио на экране машины."),
            ]),
        ]
    }
}

struct WhatsNewPage: View {
    var body: some View {
        ForEach(WhatsNew.releases, id: \.version) { r in
            Block(tr("Версия {}", r.version)) {
                ForEach(r.items, id: \.self) { Hint("• " + $0) }
            }
        }
    }
}
