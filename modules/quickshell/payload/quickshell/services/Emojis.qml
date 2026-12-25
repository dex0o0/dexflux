pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common/functions/fuzzysort.js" as Fuzzy
import Quickshell

Singleton {
    id: root
    readonly property var entries: [
        "😀 grinning face", "😃 smiling face with big eyes", "😄 smiling face with smiling eyes",
        "😁 beaming face", "😆 grinning squinting face", "😅 grinning face with sweat",
        "😂 face with tears of joy", "🤣 rolling on the floor laughing", "😊 smiling face with smiling eyes",
        "😍 smiling face with heart eyes", "🥰 smiling face with hearts", "😘 face blowing a kiss",
        "😎 smiling face with sunglasses", "🤔 thinking face", "🤨 face with raised eyebrow",
        "😴 sleeping face", "😭 loudly crying face", "😡 pouting face", "🤯 exploding head",
        "🥳 partying face", "🤓 nerd face", "👀 eyes", "👍 thumbs up", "👎 thumbs down",
        "👏 clapping hands", "🙌 raising hands", "🙏 folded hands", "🤝 handshake",
        "💀 skull", "🔥 fire", "✨ sparkles", "⭐ star", "🌙 crescent moon", "☀️ sun",
        "🌧️ cloud with rain", "⚡ high voltage", "💻 laptop", "🖥️ desktop computer",
        "⌨️ keyboard", "🖱️ computer mouse", "📱 mobile phone", "🎧 headphones",
        "🎮 video game", "🎵 musical note", "🎶 musical notes", "📚 books", "📝 memo",
        "❤️ red heart", "🖤 black heart", "💜 purple heart", "💚 green heart", "🚀 rocket",
        "🐈 cat", "🐈‍⬛ black cat", "🌹 rose", "🍕 pizza", "☕ hot beverage"
    ]
    readonly property var preparedEntries: entries.map(entry => ({
        entry: entry,
        search: Fuzzy.prepare(entry)
    }))

    function fuzzyQuery(query) {
        if (!query || query.trim() === "") return entries.slice()
        return Fuzzy.go(query, preparedEntries, { all: true, key: "search" })
            .map(result => result.obj.entry)
    }
}