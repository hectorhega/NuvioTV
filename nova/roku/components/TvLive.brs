' Abre y cierra la pantalla "TV en vivo" (IPTV) desde MainScene

sub TvLive_Open()
    hideExpanded()
    if m.iptvOpen then return
    m.iptvOpen = true
    m.iptvPrevNav = m.nav.active
    m.nav.active = "iptv"
    m.iptv.accent = m.accent
    m.iptv.visible = true
    m.iptv.active = true
    m.iptv.setFocus(true)
    Rat_Show(3)
    Mood_FxSync()
end sub

sub onTvLiveBack()
    TvLive_Close()
end sub

sub TvLive_Close()
    if not m.iptvOpen then return
    m.iptvOpen = false
    m.iptv.active = false
    m.iptv.visible = false
    Mood_FxSync()
    prev = Str_Of(m.iptvPrevNav)
    if prev = "" or prev = "iptv" then prev = m.page
    if prev = "folder" or prev = "" then prev = "home"
    m.nav.active = prev
    m.area = "nav"
    m.nav.setFocus(true)
end sub
