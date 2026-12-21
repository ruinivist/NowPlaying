/**
Credits: https://github.com/ccatterina/plasmusic-toolbar

looked handy, ty
*/

import "PlayerSource.js" as PlayerSource
import QtQml.Models
import QtQuick
import org.kde.plasma.private.mpris as Mpris

QtObject {
    id: root

    readonly property int containerRole: Qt.UserRole + 1
    readonly property int isMultiplexerRole: Qt.UserRole + 27
    property string sourceName: "any"
    property string sourcePriority: ""
    property bool sourceWhitelist: false
    property var mpris2Model
    readonly property var normalizedSourcePriority: parseSourcePriority(sourcePriority)
    // Never read players while the model is changing: the player being removed may already be
    // destroyed. Refresh once the change is finished.
    // Mpris2Model.currentPlayer and its multiplexer row can keep pointing at a destroyed player,
    // so only real player rows are used.
    property var resolvedPlayer: null
    readonly property bool ready: {
        if (!resolvedPlayer)
            return false;

        return sourceName === "any" || entriesMatch(PlayerSource.sourceName(resolvedPlayer), sourceName);
    }
    readonly property string artists: ready ? resolvedPlayer.artist : ""
    readonly property string title: ready ? resolvedPlayer.track : ""
    readonly property string album: ready ? (resolvedPlayer.album || "").trim() : ""
    readonly property int playbackStatus: ready ? resolvedPlayer.playbackStatus : Mpris.PlaybackStatus.Unknown
    readonly property int shuffle: ready ? resolvedPlayer.shuffle : Mpris.ShuffleStatus.Unknown
    readonly property string artUrl: ready ? resolvedPlayer.artUrl : ""
    readonly property int loopStatus: ready ? resolvedPlayer.loopStatus : Mpris.LoopStatus.Unknown
    readonly property double songPosition: ready ? resolvedPlayer.position : 0
    readonly property double songLength: ready ? resolvedPlayer.length : 0
    readonly property real volume: ready ? resolvedPlayer.volume : 0
    readonly property string identity: ready ? resolvedPlayer.identity : ""
    readonly property bool canGoNext: ready ? resolvedPlayer.canGoNext : false
    readonly property bool canGoPrevious: ready ? resolvedPlayer.canGoPrevious : false
    readonly property bool canPlay: ready ? resolvedPlayer.canPlay : false
    readonly property bool canPause: ready ? resolvedPlayer.canPause : false
    readonly property bool canSeek: ready ? resolvedPlayer.canSeek : false
    readonly property bool canRaise: ready ? resolvedPlayer.canRaise : false
    // To know whether Shuffle and Loop can be changed we have to check if the property is defined,
    // unlike the other commands, LoopStatus and Shuffle do not have specific properties such as
    // CanPause, CanSeek, etc.
    readonly property bool canChangeShuffle: ready ? resolvedPlayer.shuffle !== undefined : false
    readonly property bool canChangeLoopStatus: ready ? resolvedPlayer.loopStatus !== undefined : false

    function normalizedEntry(value) {
        return (value || "").toString().trim().toLowerCase();
    }

    function entriesMatch(left, right) {
        const normalizedLeft = normalizedEntry(left);
        const normalizedRight = normalizedEntry(right);
        if (!normalizedLeft || !normalizedRight)
            return false;

        return normalizedLeft === normalizedRight;
    }

    function parseSourcePriority(value) {
        return (value || "").split(",").map((entry) => {
            return normalizedEntry(entry);
        }).filter((entry) => {
            return entry.length > 0;
        });
    }

    function playerAt(row) {
        if (!mpris2Model || row < 0 || row >= mpris2Model.rowCount())
            return null;

        const index = mpris2Model.index(row, 0);
        if (mpris2Model.data(index, isMultiplexerRole))
            return null;

        return mpris2Model.data(index, containerRole);
    }

    function findPlayerByEntry(targetEntry) {
        if (!targetEntry || !mpris2Model)
            return null;

        const playerCount = mpris2Model.rowCount();
        for (let row = 0; row < playerCount; ++row) {
            const player = playerAt(row);
            if (entriesMatch(PlayerSource.sourceName(player), targetEntry))
                return player;

        }
        return null;
    }

    function refreshPlayer() {
        resolvedPlayer = resolvePlayer();
    }

    // Playing player first, then the one already shown, then the first available.
    function activePlayer() {
        const previous = resolvedPlayer;
        let fallback = null;
        for (let row = 0, count = mpris2Model.rowCount(); row < count; ++row) {
            const player = playerAt(row);
            if (!player)
                continue;

            if (player.playbackStatus === Mpris.PlaybackStatus.Playing)
                return player;

            if (!fallback || player === previous)
                fallback = player;

        }
        return fallback;
    }

    function resolvePlayer() {
        if (!mpris2Model)
            return null;

        for (const targetEntry of normalizedSourcePriority) {
            const matchedPlayer = findPlayerByEntry(targetEntry);
            if (matchedPlayer)
                return matchedPlayer;

        }
        if (sourceWhitelist && normalizedSourcePriority.length > 0)
            return null;

        return activePlayer();
    }

    function togglePlayPause() {
        if (resolvedPlayer)
            resolvedPlayer.PlayPause();

    }

    function setPosition(position) {
        if (resolvedPlayer)
            resolvedPlayer.position = position;

    }

    function next() {
        if (resolvedPlayer)
            resolvedPlayer.Next();

    }

    function previous() {
        if (resolvedPlayer)
            resolvedPlayer.Previous();

    }

    function updatePosition() {
        if (resolvedPlayer)
            resolvedPlayer.updatePosition();

    }

    function setVolume(volume) {
        if (resolvedPlayer)
            resolvedPlayer.volume = volume;

    }

    function changeVolume(delta, showOSD) {
        if (resolvedPlayer)
            resolvedPlayer.changeVolume(delta, showOSD);

    }

    function setShuffle(shuffle) {
        if (resolvedPlayer)
            resolvedPlayer.shuffle = shuffle;

    }

    function setLoopStatus(loopStatus) {
        if (resolvedPlayer)
            resolvedPlayer.loopStatus = loopStatus;

    }

    function raise() {
        if (resolvedPlayer)
            resolvedPlayer.Raise();

    }

    function formatTrackTime(s) {
        const totalSeconds = Math.floor(Number.isFinite(s) ? Math.max(0, s) : 0);
        const hours = Math.floor(totalSeconds / 3600);
        const minutes = Math.floor(totalSeconds / 60) % 60;
        const seconds = totalSeconds % 60;
        const paddedMinutes = minutes < 10 ? "0" + minutes : minutes;
        const paddedSeconds = seconds < 10 ? "0" + seconds : seconds;
        return hours > 0 ? hours + ":" + paddedMinutes + ":" + paddedSeconds : minutes + ":" + paddedSeconds;
    }

    onNormalizedSourcePriorityChanged: Qt.callLater(refreshPlayer)
    onSourceWhitelistChanged: Qt.callLater(refreshPlayer)
    Component.onCompleted: Qt.callLater(refreshPlayer)

    mpris2Model: Mpris.Mpris2Model {
        onRowsInserted: Qt.callLater(root.refreshPlayer)
        onRowsRemoved: Qt.callLater(root.refreshPlayer)
        onModelReset: Qt.callLater(root.refreshPlayer)
        onDataChanged: Qt.callLater(root.refreshPlayer)
    }

}
