pragma Singleton
import QtQuick
import "." as Root

QtObject {
    // Bar colours picked for the wallpaper (Accent.qml), null = the theme's own
    readonly property var customBg: Root.Accent.barBg ? Qt.color(Root.Accent.barBg) : null
    readonly property var customText: Root.Accent.barText ? Qt.color(Root.Accent.barText) : null
    // Light palette when the picked bar background is a light one, so what is
    // drawn on it stays readable
    readonly property bool light: customBg !== null
        && 0.299 * customBg.r + 0.587 * customBg.g + 0.114 * customBg.b > 0.5
    function fade(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    // Foreground ink: white on the dark theme, black on the light one
    function ink(a) { return light ? Qt.rgba(0, 0, 0, a) : Qt.rgba(1, 1, 1, a) }

    // Neutral grayscale palette, lifted to make white borders glow
    readonly property color bg:       light ? "#f4f4f6" : "#1c1c1c"
    readonly property color mantle:   light ? "#ececef" : "#161616"
    readonly property color surface:  light ? "#e6e6ea" : "#262626"
    readonly property color surface2: light ? "#dadade" : "#303030"
    readonly property color overlay:  light ? "#cfcfd4" : "#3a3a3a"
    readonly property color muted:    light ? "#8a8a90" : "#6a6a6a"
    readonly property color subtext:  light ? "#55555b" : "#a8a8a8"
    readonly property color text:     light ? "#1c1c1f" : "#e6e6e6"
    readonly property color bright:   light ? "#000000" : "#ffffff"

    // Accent is a neutral light grey
    readonly property color accent:   light ? "#202024" : "#e0e0e0"
    readonly property color accent2:  light ? "#77777d" : "#8a8a8a"

    // Semantic colours are colorful for state clarity
    readonly property color ok:       light ? "#3f8a4e" : "#7fb98a"
    readonly property color warn:     light ? "#9c8526" : "#d9c78a"
    readonly property color alert:    light ? "#b3672e" : "#d9a07a"
    readonly property color critical: light ? "#c0405a" : "#d97a8e"

    // ── Shared surface language ──────────────────────────────────────────
    // One surface, one hairline everywhere (bar, popouts, modals, OSD)
    readonly property color panel:         light ? Qt.rgba(0.965, 0.965, 0.97, 0.94) : Qt.rgba(0.063, 0.063, 0.071, 0.92)
    readonly property color panelSolid:    light ? "#fafafb" : "#0f0f11"
    // Frosted variant, blurred through BackgroundEffect.blurRegion
    readonly property color panelFrost:    light ? Qt.rgba(0.96, 0.96, 0.97, 0.80) : Qt.rgba(0.055, 0.055, 0.067, 0.72)
    readonly property color hairline:      ink(0.09)
    readonly property color panelHi:       ink(0.06)
    readonly property color focusRing:     ink(0.25)

    // Borders are bright white for glow effect (dark modals)
    readonly property color border:        ink(0.22)
    readonly property color borderStrong:  ink(0.40)
    readonly property color hover:         ink(0.06)
    readonly property color hoverStrong:   ink(0.12)
    readonly property color selected:      ink(0.10)
    readonly property color selectedBorder:ink(0.50)
    readonly property color backdrop:      Qt.rgba(0, 0, 0, 0.55)
    readonly property color glassHi:       ink(0.12)

    // ── Bar (flush, single hairline) ──────────────────────────────────────
    readonly property color barBg:         customBg ? fade(customBg, panel.a) : panel
    readonly property color barText:       customText ? fade(customText, 1) : light ? "#1a1a1d" : "#f2f2f4"
    readonly property color barSubtext:    customText ? fade(customText, 0.8) : light ? "#3c3c42" : "#c9c9cf"
    readonly property color barMuted:      customText ? fade(customText, 0.55) : light ? "#76767e" : "#8f8f96"
    readonly property color barAccent:     customText ? fade(customText, 1) : light ? "#000000" : "#ffffff"
    // Text/icons drawn on a barText/barAccent-coloured chip
    readonly property color barInverse:    customBg ? fade(customBg, 1) : light ? "#f2f2f4" : panelSolid
    readonly property color barBorder:     Qt.rgba(Root.Accent.color.r, Root.Accent.color.g, Root.Accent.color.b, 0.85)
    readonly property color barBorderStrong:ink(0.22)
    readonly property color barHover:      ink(0.06)
    readonly property color barHoverStrong:ink(0.10)

    // Typography
    readonly property string fontFamily: "FiraCode Nerd Font"
    readonly property string fontMono:   "FiraCode Nerd Font Mono"
    // Text, and the Material icons in the Nerd Font. fontFamily and fontMono
    // are what the panels not yet moved to these still use
    readonly property string fontUi:     "Adwaita Sans"
    readonly property string fontIcon:   "FiraCode Nerd Font"
    readonly property int textSm: 11
    readonly property int textMd: 13
    readonly property int textLg: 15
    readonly property int textXl: 20
    readonly property int iconSize: 15
    // Digits of one width, so clocks and percentages don't jitter
    readonly property var tabular: ({ "tnum": 1 })

    // Geometry
    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 14
    readonly property int radiusXl: 18

    readonly property int paddingSm: 8
    readonly property int paddingMd: 12
    readonly property int paddingLg: 18

    // Bar pill geometry (shared so overlays can attach to the bar)
    readonly property int barThickness: 34
    readonly property int barBorderWidth: 2
    // Frame round the other three sides of the screen (bar/Frame.qml)
    readonly property int frameWidth: 8
    // Radius of the frame's inner corners, where the bar's edge runs into it
    readonly property int barCorner: 14
    // Space kept past the bar's inner side for the music wave
    // (bar/MusicRipple.qml) and those curves, reserved whether or not
    // anything plays so windows never reflow
    readonly property int barWaveRoom: 15
    // The bar sits flush with the screen edge, corner to corner
    readonly property int barMarginTop: 0
    readonly property int barMarginSide: 0
}
