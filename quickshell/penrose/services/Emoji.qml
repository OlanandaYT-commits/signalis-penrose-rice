pragma Singleton

import QtQuick
import "emoji-data.js" as Data

// Emoji and symbol search by Russian or English words.
QtObject {
    function search(query, limit) {
        return Data.search(query, limit);
    }
}
