' ===== Temas =====
' El tema elegido se guarda en el registro. Cambia los fondos y los colores
' de acento (antes rosa) e iconos (antes aqua: estrellas y basura).
' Temas disponibles: "default" (Original), "rick" (Rick y Morty), "aventura" (Hora de Aventura), "aot" (ATTACK ON TITAN), "twd" (THE WALKING DEAD), "strato" (STRATOVARIUS).
function ThemeNormalize(v as Dynamic) as String
    if v = "rick" then return "rick"
    if v = "aventura" then return "aventura"
    if v = "aot" then return "aot"
    if v = "twd" then return "twd"
    if v = "strato" then return "strato"
    return "default"
end function

function ThemeGet() as String
    g = m.global
    if g <> invalid
        if g.hasField("themeName") then return g.themeName
    end if
    reg = CreateObject("roRegistrySection", "alexuper_theme")
    if reg.Exists("theme")
        return ThemeNormalize(reg.Read("theme"))
    end if
    return "default"
end function

sub ThemeInitGlobal()
    name = "default"
    reg = CreateObject("roRegistrySection", "alexuper_theme")
    if reg.Exists("theme")
        name = ThemeNormalize(reg.Read("theme"))
    end if
    if m.global.hasField("themeName")
        m.global.themeName = name
    else
        m.global.addFields({ themeName: name })
    end if
end sub

sub ThemeSet(name as String)
    name = ThemeNormalize(name)
    reg = CreateObject("roRegistrySection", "alexuper_theme")
    reg.Write("theme", name)
    reg.Flush()
    if m.global.hasField("themeName")
        m.global.themeName = name
    else
        m.global.addFields({ themeName: name })
    end if
end sub

function ThemeIsRick() as Boolean
    return ThemeGet() = "rick"
end function

function ThemeIsAdv() as Boolean
    return ThemeGet() = "aventura"
end function

function ThemeIsAot() as Boolean
    return ThemeGet() = "aot"
end function

function ThemeIsTwd() as Boolean
    return ThemeGet() = "twd"
end function

function ThemeIsStrato() as Boolean
    return ThemeGet() = "strato"
end function

function ThemeLabel() as String
    if ThemeIsStrato() then return "STRATOVARIUS"
    if ThemeIsTwd() then return "THE WALKING DEAD"
    if ThemeIsAot() then return "ATTACK ON TITAN"
    if ThemeIsAdv() then return "Hora de Aventura"
    if ThemeIsRick() then return "Rick y Morty"
    return "Xbox"
end function

' Fondo de Inicio, panel de TV en vivo y demás pantallas.
function ThemeBgSpace() as String
    if ThemeIsStrato() then return "pkg:/images/anim/strato_space_00.jpg"
    if ThemeIsTwd() then return "pkg:/images/bg_twd_space.jpg"
    if ThemeIsAot() then return "pkg:/images/anim/aot_space_00.jpg"
    if ThemeIsAdv() then return "pkg:/images/bg_adv_space.jpg"
    if ThemeIsRick() then return "pkg:/images/bg_rick_space.png"
    return "pkg:/images/bg_space.png"
end function

' Fondo de la pantalla de Ajustes.
function ThemeBgSettings() as String
    if ThemeIsStrato() then return "pkg:/images/bg_strato_settings.jpg"
    if ThemeIsTwd() then return "pkg:/images/bg_twd_settings.jpg"
    if ThemeIsAot() then return "pkg:/images/bg_aot_settings.jpg"
    if ThemeIsAdv() then return "pkg:/images/bg_adv_settings.jpg"
    if ThemeIsRick() then return "pkg:/images/bg_rick_settings.png"
    return "pkg:/images/bg_space.png"
end function

function ThemeBgM3u() as String
    if ThemeIsStrato() then return "pkg:/images/anim/strato_m3u_00.jpg"
    if ThemeIsTwd() then return "pkg:/images/anim/twd_m3u_00.jpg"
    if ThemeIsAot() then return "pkg:/images/anim/aot_m3u_00.jpg"
    if ThemeIsAdv() then return "pkg:/images/bg_adv_m3u.jpg"
    if ThemeIsRick() then return "pkg:/images/bg_rick_m3u.png"
    return "pkg:/images/bg_live_dark.jpg"
end function

' Fondos que pueden ser animados (los entiende el componente AnimBg):
' "anim:<nombre>" = cuadros en pkg:/images/anim/. Los demás temas siguen usando imagen fija.
function ThemeBgHome() as String
    if ThemeIsStrato() then return "anim:strato_space"
    if ThemeIsTwd() then return "anim:twd_space"
    if ThemeIsAot() then return "anim:aot_space"
    if ThemeIsRick() then return "anim:rick_space"
    if ThemeIsAdv() then return "anim:adv_space"
    return ThemeBgSpace()
end function
function ThemeBgM3uAnim() as String
    if ThemeIsStrato() then return "anim:strato_m3u"
    if ThemeIsTwd() then return "anim:twd_m3u"
    if ThemeIsAot() then return "anim:aot_m3u"
    if ThemeIsRick() then return "anim:rick_m3u"
    if ThemeIsAdv() then return "anim:adv_m3u"
    return ThemeBgM3u()
end function

' Colores sin canal alfa ("0xRRGGBB"); se les concatena el alfa, ej. ThemeAccentRgb() + "FF".
' Rick y Morty: verde portal (acento, con contraste suficiente para letras blancas y oscuras)
' y amarillo Morty (iconos, estrellas, bordes de foco).
' Hora de Aventura: azul Finn (acento, contraste suficiente para letras blancas)
' y amarillo Jake (iconos, estrellas, bordes de foco).
function ThemeAccentRgb() as String
    if ThemeIsStrato() then return "0x5C47C9"
    if ThemeIsTwd() then return "0x4C7A22"
    if ThemeIsAot() then return "0xB71C1C"
    if ThemeIsAdv() then return "0x1976D2"
    if ThemeIsRick() then return "0x168A38"
    return "0x107C10"
end function
function ThemeAccentLtRgb() as String
    if ThemeIsStrato() then return "0xB8A8FF"
    if ThemeIsTwd() then return "0xA5D66B"
    if ThemeIsAot() then return "0xFF8A80"
    if ThemeIsAdv() then return "0x64B5F6"
    if ThemeIsRick() then return "0x97CE4C"
    return "0x52B043"
end function
function ThemeAccent2Rgb() as String
    if ThemeIsStrato() then return "0x33267F"
    if ThemeIsTwd() then return "0x2E4A12"
    if ThemeIsAot() then return "0x7F0000"
    if ThemeIsAdv() then return "0x0D47A1"
    if ThemeIsRick() then return "0x0E5C26"
    return "0x0B5A0B"
end function
function ThemeIconRgb() as String
    if ThemeIsStrato() then return "0xFFC83D"
    if ThemeIsTwd() then return "0xFFA726"
    if ThemeIsAot() then return "0x8BC34A"
    if ThemeIsAdv() then return "0xFFC107"
    if ThemeIsRick() then return "0xF7E34B"
    return "0x9BF00B"
end function
function ThemeIconAltRgb() as String
    if ThemeIsStrato() then return "0xFFE08A"
    if ThemeIsTwd() then return "0xFFCC80"
    if ThemeIsAot() then return "0xC5E1A5"
    if ThemeIsAdv() then return "0xFFE082"
    if ThemeIsRick() then return "0xFFF08A"
    return "0x52B043"
end function
function ThemeTrashUri() as String
    if ThemeIsStrato() then return "pkg:/images/trash_strato.png"
    if ThemeIsTwd() then return "pkg:/images/trash_twd.png"
    if ThemeIsAot() then return "pkg:/images/trash_aot.png"
    if ThemeIsAdv() then return "pkg:/images/trash_adv.png"
    if ThemeIsRick() then return "pkg:/images/trash_rick.png"
    return "pkg:/images/trash_aqua.png"
end function

' Fondo del detalle de películas y series.
function ThemeBgNebula() as String
    if ThemeIsStrato() then return "pkg:/images/bg_strato_nebula.jpg"
    if ThemeIsTwd() then return "pkg:/images/bg_twd_nebula.jpg"
    if ThemeIsAot() then return "pkg:/images/bg_aot_nebula.jpg"
    if ThemeIsAdv() then return "pkg:/images/bg_adv_nebula.jpg"
    if ThemeIsRick() then return "pkg:/images/bg_rick_nebula.png"
    return "pkg:/images/bg_nebula.png"
end function
' Menú lateral izquierdo.
function ThemeRailUri() as String
    if ThemeIsStrato() then return "pkg:/images/ui_rail_strato_fhd.jpg"
    if ThemeIsTwd() then return "pkg:/images/ui_rail_twd_fhd.jpg"
    if ThemeIsAot() then return "pkg:/images/ui_rail_aot_fhd.jpg"
    if ThemeIsAdv() then return "pkg:/images/ui_rail_adv_fhd.png"
    if ThemeIsRick() then return "pkg:/images/ui_rail_rick_fhd.png"
    return "pkg:/images/ui_rail_identity_fhd.png"
end function
function ThemeRailLineColor() as String
    if ThemeIsStrato() then return "0x5C47C9FF"
    if ThemeIsTwd() then return "0x4C7A22FF"
    if ThemeIsAot() then return "0xB71C1CFF"
    if ThemeIsAdv() then return "0x1E6FC9FF"
    if ThemeIsRick() then return "0x1F7A3AFF"
    return "0x1E2A1EFF"
end function
function ThemeVodCardColor() as String
    if ThemeIsStrato() then return "0x070818CC"
    if ThemeIsTwd() then return "0x080C06C4"
    if ThemeIsAot() then return "0x120404C0"
    if ThemeIsAdv() then return "0x06122AB0"
    if ThemeIsRick() then return "0x06130CB0"
    return "0x000000CC"
end function

' Letras: siempre claras y legibles sobre el fondo del tema.
function ThemeTextRgb() as String
    if ThemeIsStrato() then return "0xFFFFFF"
    if ThemeIsTwd() then return "0xFFFFFF"
    if ThemeIsAot() then return "0xFFFFFF"
    if ThemeIsAdv() then return "0xFFFFFF"
    if ThemeIsRick() then return "0xFFFFFF"
    return "0xFFFFFF"
end function
function ThemeTextSoftRgb() as String
    if ThemeIsStrato() then return "0xE6E1FF"
    if ThemeIsTwd() then return "0xE6EEDC"
    if ThemeIsAot() then return "0xF3DEDE"
    if ThemeIsAdv() then return "0xD6E6FF"
    if ThemeIsRick() then return "0xD3EBD8"
    return "0xC9D6C9"
end function
' Fondos de filas/botones del apartado LISTAS M3U.
function ThemeRowFocusRgb() as String
    if ThemeIsStrato() then return "0x5C47C9"
    if ThemeIsTwd() then return "0x4C7A22"
    if ThemeIsAot() then return "0xB71C1C"
    if ThemeIsAdv() then return "0x1976D2"
    if ThemeIsRick() then return "0x17803A"
    return "0x107C10"
end function
function ThemeRowIdleColor() as String
    if ThemeIsStrato() then return "0x0A0A22E6"
    if ThemeIsTwd() then return "0x0B100AE6"
    if ThemeIsAot() then return "0x160707E6"
    if ThemeIsAdv() then return "0x071A33DD"
    if ThemeIsRick() then return "0x07140EDD"
    return "0x0F160FDD"
end function
function ThemeShadeColor() as String
    if ThemeIsStrato() then return "0x00000060"
    if ThemeIsTwd() then return "0x00000070"
    if ThemeIsAot() then return "0x00000070"
    if ThemeIsAdv() then return "0x00081A30"
    if ThemeIsRick() then return "0x00000058"
    return "0x00000018"
end function

' Imagen del panel de categorias de TV en vivo. Vacia = se transparenta el fondo animado de Inicio.
function ThemePanelBg() as String
    if ThemeIsAdv() or ThemeIsAot() or ThemeIsRick() or ThemeIsTwd() or ThemeIsStrato() then return ""
    return ThemeBgSpace()
end function

' Color del texto que va encima del color de acento (botones y opcion seleccionada).
function ThemeOnAccent() as String
    if ThemeIsAot() or ThemeIsTwd() or ThemeIsStrato() then return "0xFFFFFFFF"
    return "0x0D0E12FF"
end function

' ===== Resolución de reproducción (Automática / 720p / 4K) =====
' La UI de Roku se dibuja a 1080p y el sistema la escala a 720p o 4K; esto limita la calidad MÁXIMA del video.
function ResNormalize(v as Dynamic) as String
    if v = "720" then return "720"
    if v = "4k" then return "4k"
    return "auto"
end function
function ResGet() as String
    reg = CreateObject("roRegistrySection", "alexuper_res")
    if reg.Exists("res") then return ResNormalize(reg.Read("res"))
    return "auto"
end function
sub ResSet(v as String)
    reg = CreateObject("roRegistrySection", "alexuper_res")
    reg.Write("res", ResNormalize(v))
    reg.Flush()
end sub
function ResLabel() as String
    r = ResGet()
    if r = "720" then return "HD 720p"
    if r = "4k" then return "Ultra HD 4K"
    return "Automática"
end function
function ResMaxDecode() as Object
    r = ResGet()
    if r = "720" then return [1280, 720]
    if r = "4k" then return [3840, 2160]
    return [0, 0]
end function
sub ResApplyToVideo(video as Object)
    if video = invalid then return
    if video.hasField("maxVideoDecodeResolution") then video.maxVideoDecodeResolution = ResMaxDecode()
end sub
