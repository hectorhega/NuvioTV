' Teclado propio de AleXuperTV. Reemplaza al KeyboardDialog nativo para poder:
'  - tener un boton de basura (borrar todo) debajo del boton de borrar,
'  - mover el selector mas rapido (y aun mas rapido al mantener apretada la tecla),
'  - mostrar el cursor de escritura en azul y moverlo con las flechas < > (sin borrar lo escrito),
'  - sugerir palabras (texto predictivo) arriba de los numeros; en campos de URL sugiere partes de la direccion,
'  - pintar numeros y caracteres especiales con los colores del tema elegido.

sub init()
    m.title = m.top.FindNode("kbTitle")
    m.message = m.top.FindNode("kbMessage")
    m.text = m.top.FindNode("kbText")
    m.measure = m.top.FindNode("kbMeasure")
    m.cursor = m.top.FindNode("kbCursor")
    m.ring = m.top.FindNode("kbRing")
    m.keysGroup = m.top.FindNode("kbKeys")
    m.blink = m.top.FindNode("kbBlink")
    m.blink.ObserveField("fire", "OnKbBlink")
    m.blink.control = "start"
    m.holdDelay = m.top.FindNode("kbHoldDelay")
    m.holdDelay.ObserveField("fire", "OnKbHoldDelay")
    m.repeat = m.top.FindNode("kbRepeat")
    m.repeat.ObserveField("fire", "OnKbRepeat")
    m.heldKey = ""
    m.hold = 0
    m.symMode = false
    m.upper = false
    m.buttonLabels = []
    m.keys = []        ' cada tecla: { x, y, w, h, kind, ch, label, bg, lbl }
    m.grid = []        ' m.grid[fila][columna] = indice en m.keys (fila 0 = sugerencias, 1-4 = teclas, 5 = inferior)
    m.btnKeys = []     ' indices de los botones de abajo
    m.predIdx = []     ' indices de las 3 casillas de sugerencias
    m.rightCol = []    ' columna derecha por fila: borrar, basura, flecha izq., flecha der.
    m.focusIdx = -1
    m.lastCol = -1
    m.curPos = 0       ' posicion del cursor = cantidad de letras que quedan antes de el
    m.expectText = invalid
    m.scrollX = 0
    m.barW = -1
    m.mode = "word"    ' word = palabras, url = partes de direccion, none = sin sugerencias (usuario / clave)
    m.sugg = []
    for i = 0 to 2
        m.sugg.Push({ label: "", value: "", kind: "" })
    end for
    m.letterRows = [
        ["1","2","3","4","5","6","7","8","9","0"],
        ["q","w","e","r","t","y","u","i","o","p"],
        ["a","s","d","f","g","h","j","k","l","ñ"],
        ["z","x","c","v","b","n","m",".","-","_"]
    ]
    ' Capa de caracteres especiales (boton #+&): simbolos, signos de URL y letras con acento.
    m.symRows = [
        ["!","@","#","$","%","^","&","*","(",")"],
        ["-","_","=","+","[","]","{","}","\\","|"],
        [";",":","'",Chr(34),",",".","<",">","/","?"],
        ["~","¿","¡","ñ","á","é","í","ó","ú","ü"]
    ]
    ' Diccionario del texto predictivo + palabras que el usuario ya uso.
    m.dictW = PredictDictionary()
    m.dictN = []
    for each w in m.dictW
        m.dictN.Push(NormWord(w))
    end for
    LoadUserWords()
    BuildKeys()
    OnKbText()
end sub

sub BuildKeys()
    m.keysGroup.RemoveChildrenIndex(m.keysGroup.GetChildCount(), 0)
    m.keys = []
    m.grid = []
    x0 = 300
    y0 = 370
    cw = 110
    gap = 10
    rh = 94
    ' Fila 0: tres casillas de texto predictivo, justo arriba de los numeros
    px = [300, 740, 1180]
    pidx = []
    for sl = 0 to 2
        idx = AddKey(px[sl], 300, 430, 62, "pred", "", "")
        m.keys[idx].slot = sl
        pf = CreateObject("roSGNode", "Font")
        pf.uri = "font:BoldSystemFontFile"
        pf.size = 28
        m.keys[idx].lbl.font = pf
        pidx.Push(idx)
    end for
    m.predIdx = pidx
    m.grid.Push([pidx[0], pidx[0], pidx[0], pidx[0], pidx[1], pidx[1], pidx[1], pidx[2], pidx[2], pidx[2]])
    ' Filas 1-4: numeros y letras
    for r = 0 to 3
        row = []
        for c = 0 to 9
            ch = m.letterRows[r][c]
            idx = AddKey(x0 + c * (cw + gap), y0 + r * rh, cw, 84, "char", ch, ch)
            row.Push(idx)
        end for
        m.grid.Push(row)
    end for
    ' Fila 5: Aa (mayusculas), #+& (caracteres especiales), :, /, ESPACIO (4 celdas), @, ?
    row = []
    row.Push(AddKey(x0, y0 + 4 * rh, cw, 84, "shift", "", "Aa"))
    row.Push(AddKey(x0 + 1 * (cw + gap), y0 + 4 * rh, cw, 84, "sym", "", "#+&"))
    row.Push(AddKey(x0 + 2 * (cw + gap), y0 + 4 * rh, cw, 84, "char", ":", ":"))
    row.Push(AddKey(x0 + 3 * (cw + gap), y0 + 4 * rh, cw, 84, "char", "/", "/"))
    spaceW = 4 * cw + 3 * gap
    spaceIdx = AddKey(x0 + 4 * (cw + gap), y0 + 4 * rh, spaceW, 84, "char", " ", "ESPACIO")
    row.Push(spaceIdx) : row.Push(spaceIdx) : row.Push(spaceIdx) : row.Push(spaceIdx)
    row.Push(AddKey(x0 + 8 * (cw + gap), y0 + 4 * rh, cw, 84, "char", "@", "@"))
    row.Push(AddKey(x0 + 9 * (cw + gap), y0 + 4 * rh, cw, 84, "char", "?", "?"))
    m.grid.Push(row)
    ' Columna derecha: BORRAR, basura (borrar todo) y las flechas para mover el cursor
    sx = x0 + 10 * (cw + gap)
    m.delIdx = AddKey(sx, y0, cw, 84, "del", "", "BORRAR")
    m.trashIdx = AddKey(sx, y0 + rh, cw, 84, "trash", "", "")
    trash = m.keys[m.trashIdx].grp.CreateChild("Poster")
    trash.uri = ThemeTrashUri()
    trash.translation = [27, 14]
    trash.width = 56
    trash.height = 56
    trash.loadDisplayMode = "scaleToFit"
    m.curLIdx = AddKey(sx, y0 + 2 * rh, cw, 84, "curL", "", "")
    m.curRIdx = AddKey(sx, y0 + 3 * rh, cw, 84, "curR", "", "")
    arrowColor = ThemeIconRgb() + "FF"
    al = m.keys[m.curLIdx].grp.CreateChild("Poster")
    al.uri = "pkg:/images/kb_arrow_left.png"
    al.translation = [27, 14]
    al.width = 56
    al.height = 56
    al.loadDisplayMode = "scaleToFit"
    al.blendColor = arrowColor
    ar = m.keys[m.curRIdx].grp.CreateChild("Poster")
    ar.uri = "pkg:/images/kb_arrow_right.png"
    ar.translation = [27, 14]
    ar.width = 56
    ar.height = 56
    ar.loadDisplayMode = "scaleToFit"
    ar.blendColor = arrowColor
    m.rightCol = [-1, m.delIdx, m.trashIdx, m.curLIdx, m.curRIdx, -1]
    ' Botones de abajo
    m.btnKeys = []
    labels = m.buttonLabels
    n = labels.Count()
    if n = 0 then
        labels = ["Aceptar"]
        n = 1
    end if
    bw = 300
    total = n * bw + (n - 1) * 20
    bx = 300 + Int((1320 - total) / 2)
    by = y0 + 5 * rh + 24
    for i = 0 to n - 1
        idx = AddKey(bx + i * (bw + 20), by, bw, 84, "button", "", labels[i])
        m.keys[idx].btn = i
        m.btnKeys.Push(idx)
    end for
    if m.focusIdx >= m.keys.Count() or m.focusIdx < 0 then m.focusIdx = m.grid[1][0]
    ApplyLayer()
    UpdatePredict()
    PlaceRing()
end sub

' Muestra letras o caracteres especiales en las 4 filas de teclas.
sub ApplyLayer()
    rows = m.letterRows
    if m.symMode then rows = m.symRows
    for r = 0 to 3
        for c = 0 to 9
            k = m.keys[m.grid[r + 1][c]]
            k.ch = rows[r][c]
            k.lbl.text = k.ch
        end for
    end for
    for each k in m.keys
        if k.kind = "sym"
            if m.symMode then k.lbl.text = "A-Z" else k.lbl.text = "#+&"
        end if
    end for
    UpdateCaps()
    ColorKeys()
end sub

' Numeros con el color claro del tema y caracteres especiales con el color de iconos del tema.
' Las letras siguen en blanco.
sub ColorKeys()
    numColor = ThemeAccentLtRgb() + "FF"
    spcColor = ThemeIconRgb() + "FF"
    for each k in m.keys
        if k.kind = "char"
            c = "0xFFFFFFFF"
            if k.ch <> " " and Len(k.ch) = 1
                code = Asc(k.ch)
                if code >= 48 and code <= 57
                    c = numColor
                else if not IsPlainLetterCode(code)
                    c = spcColor
                end if
            end if
            k.lbl.color = c
        end if
    end for
end sub

function IsPlainLetterCode(c as Integer) as Boolean
    return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c = 241 or c = 209
end function

function IsLetterCode(c as Integer) as Boolean
    return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c >= 192
end function

function IsUpperCode(c as Integer) as Boolean
    return (c >= 65 and c <= 90) or (c >= 192 and c <= 222)
end function

function AddKey(x as Integer, y as Integer, w as Integer, h as Integer, kind as String, ch as String, label as String) as Integer
    grp = m.keysGroup.CreateChild("Group")
    grp.translation = [x, y]
    bg = grp.CreateChild("Rectangle")
    bg.width = w
    bg.height = h
    bg.color = "0x1A221AFF"
    if kind = "button" then bg.color = ThemeAccent2Rgb() + "FF"
    lbl = grp.CreateChild("Label")
    lbl.width = w
    lbl.height = h
    lbl.horizAlign = "center"
    lbl.vertAlign = "center"
    lbl.color = "0xFFFFFFFF"
    lbl.text = label
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:BoldSystemFontFile"
    font.size = 34
    if Len(label) > 3 then font.size = 26
    lbl.font = font
    key = { x: x, y: y, w: w, h: h, kind: kind, ch: ch, label: label, grp: grp, bg: bg, lbl: lbl, btn: -1, slot: -1 }
    m.keys.Push(key)
    return m.keys.Count() - 1
end function

sub PlaceRing()
    k = m.keys[m.focusIdx]
    m.ring.translation = [k.x - 6, k.y - 6]
    m.ring.width = k.w + 12
    m.ring.height = k.h + 12
    m.ring.color = ThemeIconRgb() + "FF"
    m.ring.visible = true
end sub

sub UpdateCaps()
    for each k in m.keys
        if k.kind = "char" and Len(k.label) = 1
            if m.upper then k.lbl.text = UCase(k.ch) else k.lbl.text = LCase(k.ch)
        end if
    end for
end sub

' Con autoCap, la primera letra siempre sale en mayuscula (y tambien al quedar el texto vacio).
sub OnKbAutoCap()
    if not m.top.autoCap then return
    t = CurText()
    if t = "" then
        m.upper = true
        UpdateCaps()
    end if
end sub

sub OnKbTitle()
    m.title.text = m.top.title
    ' Segun el titulo se decide que sugerir: direcciones (URL / servidor), nada (usuario / clave) o palabras.
    tt = UCase(m.top.title)
    m.mode = "word"
    if Instr(1, tt, "URL") > 0 or Instr(1, tt, "SERVIDOR") > 0 then m.mode = "url"
    if Instr(1, tt, "CLAVE") > 0 or Instr(1, tt, "USUARIO") > 0 then m.mode = "none"
    UpdatePredict()
end sub

sub OnKbMessage()
    m.message.text = m.top.message
end sub

sub OnKbButtons()
    m.buttonLabels = m.top.buttons
    if m.buttonLabels = invalid then m.buttonLabels = []
    m.focusIdx = -1
    BuildKeys()
end sub

function CurText() as String
    t = m.top.text
    if t = invalid then t = ""
    return t
end function

' Cambia el texto y la posicion del cursor a la vez.
sub CommitText(newText as String, newPos as Integer)
    old = CurText()
    m.curPos = newPos
    m.expectText = newText
    m.top.text = newText
    if m.top.autoCap
        if newText = "" then
            m.upper = true
            UpdateCaps()
            UpdatePredict()
        else if old = ""
            m.upper = false
            UpdateCaps()
            UpdatePredict()
        end if
    end if
end sub

sub OnKbText()
    t = CurText()
    ' Si el texto lo cambio otra pantalla (no este teclado), el cursor se va al final.
    external = true
    if m.expectText <> invalid
        if t = m.expectText then external = false
    end if
    if external then m.curPos = Len(t)
    m.expectText = t
    if m.curPos > Len(t) then m.curPos = Len(t)
    m.text.text = t
    UpdateCursor()
    UpdatePredict()
end sub

' Ancho en pixeles del texto s (se mide con una barra "|" al final para contar bien los espacios finales).
function TextWidth(s as String) as Float
    if s = "" then return 0
    if m.barW < 0
        m.measure.text = "|"
        m.barW = m.measure.BoundingRect().width
    end if
    m.measure.text = s + "|"
    return m.measure.BoundingRect().width - m.barW
end function

' Pone el cursor en su posicion dentro del texto y desplaza el texto para que siempre se vea.
sub UpdateCursor()
    t = CurText()
    cx = TextWidth(Left(t, m.curPos))
    tw = cx
    if m.curPos < Len(t) then tw = TextWidth(t)
    maxW = 1250
    off = m.scrollX
    if cx + off > maxW then off = maxW - cx
    if cx + off < 40 then off = 40 - cx
    if tw + off < maxW then off = maxW - tw
    if off > 0 then off = 0
    m.scrollX = off
    m.text.translation = [off, 0]
    m.cursor.translation = [cx + off + 3, 17]
    m.cursor.visible = true
    m.blink.control = "stop"
    m.blink.control = "start"
end sub

sub OnKbBlink()
    m.cursor.visible = not m.cursor.visible
end sub

sub OnKbClose()
    if not m.top.close then return
    m.blink.control = "stop"
    StopRepeat()
    parent = m.top.GetParent()
    if parent <> invalid then parent.RemoveChild(m.top)
    if m.top.returnFocus <> invalid then m.top.returnFocus.SetFocus(true)
    m.top.wasClosed = true
end sub

' ===== Edicion en la posicion del cursor =====
sub TypeChar(ch as String)
    t = CurText()
    if Len(t) >= 400 then return
    if m.upper then ch = UCase(ch) else ch = LCase(ch)
    CommitText(Left(t, m.curPos) + ch + Mid(t, m.curPos + 1), m.curPos + Len(ch))
end sub

sub DeleteChar()
    t = CurText()
    if t = "" or m.curPos <= 0 then return
    CommitText(Left(t, m.curPos - 1) + Mid(t, m.curPos + 1), m.curPos - 1)
end sub

sub DeleteAll()
    CommitText("", 0)
end sub

sub MoveCursor(d as Integer)
    t = CurText()
    p = m.curPos + d
    if p < 0 then p = 0
    if p > Len(t) then p = Len(t)
    m.curPos = p
    UpdateCursor()
    UpdatePredict()
end sub

' ===== Texto predictivo =====
function MakeSugg(v as String, kind as String) as Object
    return { label: v, value: v, kind: kind }
end function

function WordStart(t as String, cpos as Integer) as Integer
    i = cpos
    while i > 0
        if not IsLetterCode(Asc(Mid(t, i, 1))) then exit while
        i = i - 1
    end while
    return i
end function

function WordEnd(t as String, cpos as Integer) as Integer
    j = cpos
    while j < Len(t)
        if not IsLetterCode(Asc(Mid(t, j + 1, 1))) then exit while
        j = j + 1
    end while
    return j
end function

' Quita acentos y pasa a minusculas, para que "pelicula" encuentre "película".
function NormWord(s as String) as String
    accents = "áàäâéèëêíìïîóòöôúùüûÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛ"
    plain = "aaaaeeeeiiiioooouuuuAAAAEEEEIIIIOOOOUUUU"
    out = ""
    for i = 1 to Len(s)
        ch = Mid(s, i, 1)
        j = Instr(1, accents, ch)
        if j > 0 then ch = Mid(plain, j, 1)
        out = out + ch
    end for
    return LCase(out)
end function

' Mayusculas de la sugerencia segun lo que ya escribio el usuario.
function CaseFor(w as String, prefix as String) as String
    if w = "" then return w
    for i = 2 to Len(w)
        if IsUpperCode(Asc(Mid(w, i, 1))) then return w
    end for
    storedUpper = IsUpperCode(Asc(Left(w, 1)))
    capital = false
    if prefix <> ""
        if IsUpperCode(Asc(Left(prefix, 1)))
            if Len(prefix) > 1
                allUp = true
                for i = 1 to Len(prefix)
                    if not IsUpperCode(Asc(Mid(prefix, i, 1))) then allUp = false
                end for
                if allUp then return UCase(w)
            end if
            capital = true
        end if
    else if m.upper
        capital = true
    end if
    if storedUpper then return w
    if capital then return UCase(Left(w, 1)) + Mid(w, 2)
    return w
end function

sub AddWordSugg(out as Object, seen as Object, w as String, nw as String, prefix as String)
    if out.Count() >= 3 then return
    if nw = "" or seen.DoesExist(nw) then return
    seen[nw] = true
    c = CaseFor(w, prefix)
    out.Push(MakeSugg(c, "word"))
end sub

function WordSuggestions(t as String, cpos as Integer) as Object
    out = []
    seen = {}
    ws = WordStart(t, cpos)
    prefix = Mid(t, ws + 1, cpos - ws)
    np = NormWord(prefix)
    lp = Len(np)
    if lp = 0
        for each u in m.userWords
            AddWordSugg(out, seen, u, NormWord(u), "")
            if out.Count() >= 3 then exit for
        end for
        if t = ""
            defs = ["Película", "Serie", "Canal"]
        else
            defs = ["de", "la", "el"]
        end if
        for each d in defs
            AddWordSugg(out, seen, d, NormWord(d), "")
        end for
        return out
    end if
    for each u in m.userWords
        nu = NormWord(u)
        if Len(nu) > lp and Left(nu, lp) = np then AddWordSugg(out, seen, u, nu, prefix)
        if out.Count() >= 3 then exit for
    end for
    for i = 0 to m.dictW.Count() - 1
        if out.Count() >= 3 then exit for
        nd = m.dictN[i]
        if Len(nd) > lp and Left(nd, lp) = np then AddWordSugg(out, seen, m.dictW[i], nd, prefix)
    end for
    return out
end function

' Sugerencias para campos de direccion: protocolo, dominio, puerto y parametros tipicos de listas M3U.
function UrlSuggestions(t as String) as Object
    out = []
    lt = LCase(t)
    p = Instr(1, lt, "://")
    after = lt
    if p = 0
        for each u in ["http://", "https://", "www."]
            if Left(u, Len(lt)) = lt then out.Push(MakeSugg(u, "all"))
        end for
        if out.Count() > 0 then return out
    else
        after = Mid(lt, p + 3)
    end if
    last = Right(lt, 1)
    if Instr(1, after, "/") = 0
        if after = ""
            vals = ["www.", "192.168."]
        else if last = ":"
            vals = ["8080", "80", "25461"]
        else if last = "."
            vals = ["com", "net", "tv"]
        else if Instr(1, after, ".") = 0
            vals = [".com", ".tv", ":8080"]
        else if Instr(1, after, ":") = 0
            vals = [":8080", ":80", "/get.php?username="]
        else
            vals = ["/get.php?username=", "/player_api.php?username=", "/playlist.m3u"]
        end if
    else
        if last = "/"
            vals = ["get.php?username=", "player_api.php?username=", "playlist.m3u"]
        else if last = "?"
            vals = ["username="]
        else if Instr(1, lt, "username=") > 0
            if Instr(1, lt, "password=") = 0
                vals = ["&password="]
            else if Instr(1, lt, "type=") = 0
                vals = ["&type=m3u_plus", "&type=m3u"]
            else if Instr(1, lt, "output=") = 0
                vals = ["&output=ts", "&output=m3u8"]
            else
                vals = []
            end if
        else
            vals = []
        end if
    end if
    for each v in vals
        out.Push(MakeSugg(v, "raw"))
    end for
    return out
end function

function HasSuggestions() as Boolean
    for each s in m.sugg
        if s.value <> "" then return true
    end for
    return false
end function

' Tecla de sugerencia a enfocar: la pedida si tiene texto, si no la primera con texto, si no la tecla "1".
function SlotKey(slot as Integer) as Integer
    for d = 0 to 2
        sl = (slot + d) mod 3
        if m.sugg[sl].value <> "" then return m.predIdx[sl]
    end for
    return m.grid[1][0]
end function

sub UpdatePredict()
    if m.predIdx.Count() < 3 or m.keys.Count() < 3 then return
    t = CurText()
    arr = []
    if m.mode = "url"
        arr = UrlSuggestions(t)
    else if m.mode = "word"
        arr = WordSuggestions(t, m.curPos)
    end if
    m.sugg = []
    for i = 0 to 2
        sg = { label: "", value: "", kind: "" }
        if i < arr.Count() then sg = arr[i]
        m.sugg.Push(sg)
        k = m.keys[m.predIdx[i]]
        k.lbl.text = sg.label
        if sg.value = "" then k.bg.color = "0x1A1C25FF" else k.bg.color = "0x2E3140FF"
    end for
    ' Si el selector estaba en una casilla que quedo vacia, pasa a otra.
    if m.focusIdx >= 0 and m.focusIdx < m.keys.Count()
        cur = m.keys[m.focusIdx]
        if cur.kind = "pred" and m.sugg[cur.slot].value = "" then
            m.focusIdx = SlotKey(cur.slot)
            PlaceRing()
        end if
    end if
end sub

sub ApplySuggestion(slot as Integer)
    sg = m.sugg[slot]
    if sg.value = "" then return
    t = CurText()
    cpos = m.curPos
    if sg.kind = "word"
        ws = WordStart(t, cpos)
        we = WordEnd(t, cpos)
        tail = Mid(t, we + 1)
        lead = " "
        if Left(tail, 1) = " " then lead = ""
        newText = Left(t, ws) + sg.value + lead + tail
        if Len(newText) > 400 then return
        if m.mode = "word" then LearnWord(sg.value)
        CommitText(newText, ws + Len(sg.value) + 1)
    else if sg.kind = "all"
        CommitText(sg.value, Len(sg.value))
    else
        if Len(t) + Len(sg.value) > 400 then return
        CommitText(Left(t, cpos) + sg.value + Mid(t, cpos + 1), cpos + Len(sg.value))
    end if
end sub

' ===== Palabras que el usuario ya uso (se guardan en el registro) =====
sub LoadUserWords()
    m.userWords = []
    reg = CreateObject("roRegistrySection", "alexuper_kb")
    if reg.Exists("w")
        raw = reg.Read("w")
        for each p in raw.Split("|")
            if Len(p) > 0 then m.userWords.Push(p)
        end for
    end if
end sub

sub LearnWord(w as String)
    if Len(w) < 3 then return
    nw = NormWord(w)
    list = [w]
    for each u in m.userWords
        if NormWord(u) <> nw and list.Count() < 100 then list.Push(u)
    end for
    m.userWords = list
    joined = ""
    for each u in list
        if joined <> "" then joined = joined + "|"
        joined = joined + u
    end for
    reg = CreateObject("roRegistrySection", "alexuper_kb")
    reg.Write("w", joined)
    reg.Flush()
end sub

' Aprende las palabras del texto final (solo en campos de palabras, nunca en usuario / clave / URL).
sub LearnText(t as String)
    i = 1
    n = Len(t)
    while i <= n
        if IsLetterCode(Asc(Mid(t, i, 1)))
            j = i
            while j < n
                if not IsLetterCode(Asc(Mid(t, j + 1, 1))) then exit while
                j = j + 1
            end while
            LearnWord(Mid(t, i, j - i + 1))
            i = j + 1
        else
            i = i + 1
        end if
    end while
end sub

' ===== Navegacion con el control remoto =====
' Fila y columna de la tecla enfocada dentro de la cuadricula (-1 si esta en la columna derecha o en los botones).
function FocusRowCol() as Object
    for r = 0 to m.grid.Count() - 1
        for c = 0 to m.grid[r].Count() - 1
            if m.grid[r][c] = m.focusIdx then return { r: r, c: c }
        end for
    end for
    return { r: -1, c: -1 }
end function

' Fila (1-4) de la tecla enfocada en la columna derecha, o -1.
function RightColRow() as Integer
    for r = 1 to 4
        if m.rightCol[r] = m.focusIdx then return r
    end for
    return -1
end function

sub MoveHoriz(dir as Integer, jump as Integer)
    for s = 1 to jump
        rc = FocusRowCol()
        if rc.r = 0
            ' Casillas de sugerencias: se saltan las vacias.
            sl = m.keys[m.focusIdx].slot
            for d = 1 to 3
                nsl = (sl + dir * d + 6) mod 3
                if m.sugg[nsl].value <> "" then
                    m.focusIdx = m.predIdx[nsl]
                    exit for
                end if
            end for
        else if rc.r > 0
            c = rc.c
            curIdx = m.grid[rc.r][c]
            ' Avanza hasta salir de la tecla actual (ESPACIO ocupa varias celdas).
            moved = 0
            while moved < 12
                c = c + dir
                moved = moved + 1
                if c < 0 or c > 9
                    ' Sale de la cuadricula: columna derecha (borrar / basura / flechas) o vuelta al otro lado.
                    if rc.r <= 4
                        m.focusIdx = m.rightCol[rc.r]
                        exit while
                    end if
                    if c > 9 then c = 0 else c = 9
                end if
                if m.grid[rc.r][c] <> curIdx
                    m.focusIdx = m.grid[rc.r][c]
                    exit while
                end if
            end while
        else if RightColRow() > 0
            r = RightColRow()
            if dir > 0 then m.focusIdx = m.grid[r][0] else m.focusIdx = m.grid[r][9]
        else
            ' Botones de abajo: se recorren de lado a lado.
            bpos = 0
            for i = 0 to m.btnKeys.Count() - 1
                if m.btnKeys[i] = m.focusIdx then bpos = i
            end for
            bpos = bpos + dir
            if bpos < 0 then bpos = m.btnKeys.Count() - 1
            if bpos >= m.btnKeys.Count() then bpos = 0
            m.focusIdx = m.btnKeys[bpos]
        end if
    end for
end sub

sub MoveVert(dir as Integer)
    rc = FocusRowCol()
    if rc.r >= 0
        r = rc.r + dir
        ' La fila de sugerencias se salta si no hay ninguna.
        if r = 0 and not HasSuggestions() then r = r + dir
        if r < 0 or r > 5
            m.focusIdx = m.btnKeys[0]
            return
        end if
        if r = 0
            m.lastCol = rc.c
            m.focusIdx = SlotKey(m.keys[m.grid[0][rc.c]].slot)
        else if rc.r = 0
            sl = m.keys[m.focusIdx].slot
            cols = [1, 5, 8]
            col = cols[sl]
            if m.lastCol >= 0
                if m.keys[m.grid[0][m.lastCol]].slot = sl then col = m.lastCol
            end if
            m.focusIdx = m.grid[r][col]
        else
            m.focusIdx = m.grid[r][rc.c]
        end if
        return
    end if
    rr = RightColRow()
    if rr > 0
        r = rr + dir
        if r < 1
            if HasSuggestions() then m.focusIdx = SlotKey(2) else m.focusIdx = m.btnKeys[0]
        else if r > 4
            m.focusIdx = m.grid[5][9]
        else
            m.focusIdx = m.rightCol[r]
        end if
    else
        ' Botones de abajo: arriba vuelve a la fila inferior, abajo a la primera fila.
        if dir < 0
            m.focusIdx = m.grid[5][0]
        else if HasSuggestions()
            m.focusIdx = SlotKey(0)
        else
            m.focusIdx = m.grid[1][0]
        end if
    end if
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    isNav = (key = "left" or key = "right" or key = "up" or key = "down")
    if isNav
        if press
            ' Las repeticiones que manda el sistema se ignoran: el temporizador manda el ritmo.
            if m.heldKey = key then return true
            StopRepeat()
            m.heldKey = key
            m.hold = 0
            NavStep(key, 1)
            m.holdDelay.control = "start"
        else if key = m.heldKey
            StopRepeat()
        end if
        return true
    end if
    if not press then return true
    StopRepeat()
    ' Teclado fisico / teclado de la app Roku del celular: llegan como "Lit_x", "Backspace" y "Enter".
    lk = LCase(key)
    if Left(lk, 4) = "lit_"
        TypeLiteral(Mid(key, 5))
        return true
    else if lk = "backspace"
        DeleteChar()
        return true
    else if lk = "enter"
        SubmitFromKeyboard()
        return true
    end if
    if key = "OK"
        PressFocused()
    else if key = "rev"
        DeleteChar()
    else if key = "fwd"
        TypeChar(" ")
    else if key = "replay"
        DeleteAll()
    else if key = "back"
        m.top.close = true
    end if
    return true
end function

sub NavStep(key as String, jump as Integer)
    if key = "left"
        MoveHoriz(-1, jump)
    else if key = "right"
        MoveHoriz(1, jump)
    else if key = "up"
        MoveVert(-1)
    else if key = "down"
        MoveVert(1)
    end if
    PlaceRing()
end sub

' Mientras la tecla de navegacion siga apretada, el selector sigue moviendose solo y acelera.
sub OnKbHoldDelay()
    if m.heldKey = "" then return
    m.repeat.control = "start"
    OnKbRepeat()
end sub

sub OnKbRepeat()
    if m.heldKey = "" then
        m.repeat.control = "stop"
        return
    end if
    m.hold = m.hold + 1
    ' Seguro: si nunca llega el aviso de soltar la tecla, se detiene solo (~7 s).
    if m.hold > 100
        StopRepeat()
        return
    end if
    jump = 1
    if m.hold >= 8 then jump = 2
    if m.hold >= 20 then jump = 3
    if m.heldKey = "up" or m.heldKey = "down"
        if m.hold mod 3 <> 0 then return
    end if
    NavStep(m.heldKey, jump)
end sub

sub StopRepeat()
    m.heldKey = ""
    m.hold = 0
    m.holdDelay.control = "stop"
    m.repeat.control = "stop"
end sub

sub PressFocused()
    k = m.keys[m.focusIdx]
    if k.kind = "char"
        TypeChar(k.ch)
    else if k.kind = "del"
        DeleteChar()
    else if k.kind = "trash"
        DeleteAll()
    else if k.kind = "curL"
        MoveCursor(-1)
    else if k.kind = "curR"
        MoveCursor(1)
    else if k.kind = "pred"
        ApplySuggestion(k.slot)
    else if k.kind = "shift"
        m.upper = not m.upper
        UpdateCaps()
        UpdatePredict()
    else if k.kind = "sym"
        m.symMode = not m.symMode
        ApplyLayer()
    else if k.kind = "button"
        if m.mode = "word" then LearnText(CurText())
        m.top.buttonSelected = k.btn
    end if
end sub

' Inserta en el cursor un caracter escrito con un teclado externo (respeta mayusculas y acentos tal como llegan).
sub TypeLiteral(ch as String)
    if Len(ch) > 1 and Left(ch, 1) = "%" then ch = ch.DecodeUri()
    if Len(ch) <> 1 then return
    if Asc(ch) < 32 then return
    t = CurText()
    if Len(t) >= 400 then return
    CommitText(Left(t, m.curPos) + ch + Mid(t, m.curPos + 1), m.curPos + 1)
end sub

' Enter del teclado externo = primer boton (Buscar / Aceptar / Guardar...), salvo que sea "Cancelar".
sub SubmitFromKeyboard()
    if m.btnKeys.Count() = 0 then return
    k = m.keys[m.btnKeys[0]]
    if LCase(k.label) = "cancelar" then return
    if m.mode = "word" then LearnText(CurText())
    m.top.buttonSelected = k.btn
end sub
