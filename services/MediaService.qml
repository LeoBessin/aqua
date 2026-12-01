pragma Singleton
// MediaService.qml — the MPRIS player the shell shows: the one playing, else
// the most recently active, else the first. Position ticks once a second while
// playing (MPRIS does not push position updates).
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var players: Demo.enabled ? [Demo.player] : Mpris.players.values
    property var _lastActive: null
    readonly property var player: {
        var playing = players.find(p => p.isPlaying)
        if (playing) return playing
        if (_lastActive && players.indexOf(_lastActive) >= 0) return _lastActive
        return players.length > 0 ? players[0] : null
    }
    onPlayerChanged: if (player && player.isPlaying) _lastActive = player

    readonly property bool active: player !== null
    readonly property bool playing: player ? player.isPlaying : false
    readonly property string title: player ? (player.trackTitle || player.identity || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property real length: player && player.lengthSupported ? player.length : 0
    property real position: 0

    signal trackChanged

    Connections {
        target: root.player
        function onTrackTitleChanged() { root.trackChanged() }
        function onPositionChanged() { root.position = root.player.position }
        function onIsPlayingChanged() { if (root.player.isPlaying) root._lastActive = root.player }
    }
    Timer {
        interval: 1000
        running: root.playing
        repeat: true
        onTriggered: if (root.player && root.player.positionSupported) root.position = root.player.position
    }

    function toggle()   { if (player && player.canTogglePlaying) player.togglePlaying() }
    function next()     { if (player && player.canGoNext) player.next() }
    function previous() { if (player && player.canGoPrevious) player.previous() }
    function seek(frac) {
        if (!player || !player.canSeek || length <= 0) return
        player.position = frac * length
        position = frac * length
    }
    function raise()    { if (player && player.canRaise) player.raise() }
    function cycleLoop() {
        if (!player || !player.loopSupported) return
        player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                         : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track
                         : MprisLoopState.None
    }
    function toggleShuffle() { if (player && player.shuffleSupported) player.shuffle = !player.shuffle }

    function fmt(sec) {
        sec = Math.max(0, Math.floor(sec))
        var m = Math.floor(sec / 60), s = sec % 60
        return m + ":" + (s < 10 ? "0" : "") + s
    }
}
