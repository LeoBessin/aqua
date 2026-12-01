pragma Singleton
// VolumeService.qml — PipeWire output + input, no subprocesses.
//
// Follows PipeWire's default sink and source, so switching devices (plugging
// headphones in) is picked up live. PwNode.audio is null unless the node is
// tracked, hence the PwObjectTracker over whichever nodes are current.
//
// The old bar bound `Pipewire.defaultSource`, which does not exist (the API is
// `defaultAudioSource`) and never tracked it, so its mic toggle did nothing.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    PwObjectTracker { objects: [root.sink, root.source].filter(n => !!n) }

    readonly property PwNodeAudio audio: sink ? sink.audio : null
    readonly property PwNodeAudio micAudio: source ? source.audio : null

    readonly property bool available: audio !== null
    readonly property int  volume: audio ? Math.round(audio.volume * 100) : 0
    readonly property bool muted:  audio ? audio.muted : false
    readonly property bool micAvailable: micAudio !== null
    readonly property int  micVolume: micAudio ? Math.round(micAudio.volume * 100) : 0
    readonly property bool micMuted:  micAudio ? micAudio.muted : false

    readonly property string sinkName: sink ? (sink.description || sink.nickname || sink.name) : ""
    readonly property string sourceName: source ? (source.description || source.nickname || source.name) : ""

    // Hardware audio devices (not app streams), for the device pickers.
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)

    readonly property real step: 0.05

    // Emitted for any change, from any source (keys, pavucontrol, the shell),
    // after startup settles — the Dynamic Island turns these into its OSD.
    signal volumeAdjusted
    signal micAdjusted
    property bool _settled: false
    Timer { interval: 1500; running: true; onTriggered: root._settled = true }
    onVolumeChanged: if (_settled) volumeAdjusted()
    onMutedChanged:  if (_settled) volumeAdjusted()
    onMicMutedChanged: if (_settled) micAdjusted()

    function toggleMute() { if (audio) audio.muted = !audio.muted }
    function toggleMicMute() { if (micAudio) micAudio.muted = !micAudio.muted }

    // delta > 0 raises, < 0 lowers. Capped at 100% like niri's `wpctl -l 1` bind.
    function setVolume(delta) {
        if (!audio) return
        if (audio.muted && delta > 0) audio.muted = false
        audio.volume = Math.max(0, Math.min(1, audio.volume + (delta > 0 ? step : -step)))
    }
    function setVolumePercent(percent) {
        if (!audio) return
        audio.volume = Math.max(0, Math.min(1, percent / 100))
        if (audio.muted && percent > 0) audio.muted = false
    }
    function setMicPercent(percent) {
        if (micAudio) micAudio.volume = Math.max(0, Math.min(1, percent / 100))
    }
    function setDefaultSink(node)   { Pipewire.preferredDefaultAudioSink = node }
    function setDefaultSource(node) { Pipewire.preferredDefaultAudioSource = node }

    function icon() {
        if (muted || volume === 0) return "volume_off"
        if (volume < 34) return "volume_mute"
        if (volume < 67) return "volume_down"
        return "volume_up"
    }
}
