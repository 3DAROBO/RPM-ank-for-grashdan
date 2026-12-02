#Requires AutoHotkey v2.0
#SingleInstance Ignore

Persistent()
SetKeyDelay(25, 30)
SetWinDelay(50)

dataDir := A_AppData "\CivilRP"
dataFile := dataDir "\scenes.tsv"
prefsFile := dataDir "\preferences.tsv"
keyNames := [""]
Loop 12
    keyNames.Push("F" . A_Index)
Loop 9
    keyNames.Push("^!" . A_Index)

scenes := []
registered := []
manualWindow := 0
manualResult := ""
manualMark := "[в чат] "
settingsOpen := false
selected := 0
gameWindow := 0
playing := false
stopRequested := false

try {
    prefs := LoadPreferences()
    scenes := LoadScenes()
    ValidateBindings(prefs, scenes)
} catch Error as err {
    MsgBox("Не удалось прочитать данные программы.`n" . dataFile . "`n`n" . err.Message,
        "Отыгровки гражданина", "Iconx")
    ExitApp()
}

app := Gui(, "Отыгровки гражданина")
app.BackColor := "F2F5FA"
app.MarginX := 24
app.MarginY := 20
app.SetFont("s21 w650 c162B40", "Segoe UI")
app.AddText("xm ym w768 h42", "Отыгровки гражданина")
app.SetFont("s10 norm c455B70")
shortcutHint := app.AddText("xm y+2 w768 h24", "")
app.SetFont("s11 w600 c162B40")
app.AddText("xm y+18 w232 h25", "Мои отыгровки")
app.AddText("x276 yp w516 h25", "Название")
app.SetFont("s10 norm c13263A")
sceneList := app.AddListBox("xm y+4 w232 h286")
nameEdit := app.AddEdit("x276 yp w516 h28")
app.SetFont("s11 w600 c162B40")
app.AddText("x276 y+12 w516 h24", "Строки для отправки в чат")
app.SetFont("s10 norm c13263A")
; Use the Windows rich edit control for multiline text.
DllCall("LoadLibraryW", "Str", "Msftedit.dll", "Ptr")
bodyEdit := app.AddCustom("ClassRICHEDIT50W x276 y+4 w516 h194 +0x00A11044")
SendMessage(0x445, 0, 1, bodyEdit.Hwnd)  ; EM_SETEVENTMASK, ENM_CHANGE
app.SetFont("s9 norm c455B70")
app.AddText("x276 y+5 w516 h34", "Поставь курсор на строку и нажми «В чат / Авто», чтобы переключить её режим.")
markBtn := app.AddButton("x276 y+1 w158 h30", "В чат / Авто")
app.AddText("x450 yp+7 w162 h24", "[в чат] — отправишь сам")
app.AddText("x620 yp w50 h24", "Бинд")
sceneKey := app.AddDropDownList("x675 yp-5 w117 Choose1", KeyLabels())
fromPause := app.AddCheckbox("x276 y+10 w516 h24 Checked" . prefs.FromPause,
    "Minecraft открыт на меню Esc")
app.SetFont("s10 norm c13263A")
newBtn := app.AddButton("xm y+14 w112 h34", "Добавить")
deleteBtn := app.AddButton("x+8 yp w112 h34", "Удалить")
saveBtn := app.AddButton("x276 yp w116 h34", "Сохранить")
app.SetFont("s9 norm c455B70")
app.AddText("x405 yp+8 w126 h24", "Интервал отправки")
app.SetFont("s10 norm c13263A")
delayChoice := app.AddDropDownList("x538 yp-6 w84 Choose2", ["0,8 с", "1,5 с", "2,5 с"])
playBtn := app.AddButton("x+10 yp-2 w160 h34", "Воспроизвести")
app.SetFont("s9 norm c455B70")
status := app.AddText("xm y+15 w768 h38", "")
settingsBtn := app.AddButton("x640 y24 w152 h34", "Горячие клавиши")

sceneList.OnEvent("Change", OnSelect)
nameEdit.OnEvent("Change", (*) => UpdateButtons())
markBtn.OnEvent("Click", ToggleManualLine)
sceneKey.OnEvent("Change", (*) => UpdateButtons())
fromPause.OnEvent("Click", SavePausePreference)
settingsBtn.OnEvent("Click", ShowSettings)
OnMessage(0x111, OnEditorCommand)
newBtn.OnEvent("Click", NewScene)
deleteBtn.OnEvent("Click", DeleteScene)
saveBtn.OnEvent("Click", SaveScene)
playBtn.OnEvent("Click", (*) => PlayScene(bodyEdit.Text))
app.OnEvent("Close", CloseApp)
A_TrayMenu.Delete()
A_TrayMenu.Add("Открыть меню", ShowMenu)
A_TrayMenu.Add("Выход", CloseApp)
A_TrayMenu.Default := "Открыть меню"

RegisterBindings()
app.Show("w816 h613")
UpdateList()
LoadEditor(scenes.Length ? 1 : 0)
SetIdleStatus()
return

#HotIf manualWindow && WinActive("ahk_id " . manualWindow)
~*$Enter Up::FinishManual("sent")
~*$NumpadEnter Up::FinishManual("sent")
~*$Esc Up::FinishManual("cancelled")
#HotIf

GameHotkeys(*) {
    return !playing && !settingsOpen && IsGame(WinExist("A"))
}

StopHotkey(*) {
    return playing
}

KeyLabels() {
    labels := ["Без бинда"]
    for key in keyNames {
        if key != ""
            labels.Push(KeyLabel(key))
    }
    return labels
}

KeyLabel(key) {
    return StrReplace(key, "^!", "Ctrl+Alt+")
}

KeyIndex(key) {
    for index, name in keyNames {
        if name = key
            return index
    }
    throw Error("Неизвестная клавиша: " . key)
}

ValidateBindings(settings, library) {
    used := Map()
    for binding in [[settings.Menu, "Открыть меню"], [settings.Play, "Воспроизвести выбранное"],
        [settings.Stop, "Остановить"]] {
        ValidateKey(binding[1], binding[2], used)
    }
    for scene in library {
        if scene.Key != ""
            ValidateKey(scene.Key, scene.Name, used)
    }
}

ValidateKey(key, title, used) {
    if KeyIndex(key) = 1
        throw Error("Выберите клавишу для «" . title . "».")
    if used.Has(key)
        throw Error(KeyLabel(key) . " уже назначена на «" . used[key] . "». Выберите другую клавишу.")
    used[key] := title
}

RegisterBindings() {
    global registered
    HotIf(GameHotkeys)
    for key in registered
        Hotkey(key, "Off")
    Hotkey(prefs.Menu, ShowMenu, "On")
    Hotkey(prefs.Play, PlaySelected, "On")
    registered := [prefs.Menu, prefs.Play]
    for index, scene in scenes {
        if scene.Key != "" {
            Hotkey(scene.Key, PlaySaved.Bind(index), "On")
            registered.Push(scene.Key)
        }
    }

    HotIf(StopHotkey)
    static previousStop := ""
    if previousStop != ""
        Hotkey(previousStop, "Off")
    Hotkey(prefs.Stop, RequestStop, "On")
    previousStop := prefs.Stop
    HotIf()
    shortcutHint.Text := KeyLabel(prefs.Menu) . " — меню     •     " . KeyLabel(prefs.Play)
        . " — запуск     •     " . KeyLabel(prefs.Stop) . " — стоп"
}

ShowSettings(*) {
    global settingsOpen
    if settingsOpen || playing
        return
    settingsOpen := true
    dialog := Gui("+Owner" . app.Hwnd . " -MinimizeBox -MaximizeBox", "Горячие клавиши")
    dialog.SetFont("s10", "Segoe UI")
    labels := KeyLabels()
    labels.RemoveAt(1)
    choices := Map()
    for field in [["Menu", "Открыть меню"], ["Play", "Воспроизвести выбранное"], ["Stop", "Остановить"]] {
        dialog.AddText("xm w220 h23", field[2])
        choices[field[1]] := dialog.AddDropDownList("x+12 yp w128 Choose" . (KeyIndex(prefs.%field[1]%) - 1), labels)
    }
    dialog.AddButton("xm y+15 w120 Default", "Сохранить").OnEvent("Click", SaveSettings.Bind(dialog, choices))
    dialog.AddButton("x+8 yp w100", "Отмена").OnEvent("Click", (*) => CloseSettings(dialog))
    dialog.OnEvent("Close", (*) => CloseSettings(dialog))
    dialog.OnEvent("Escape", (*) => CloseSettings(dialog))
    app.Opt("+Disabled")
    dialog.Show()
}

SaveSettings(dialog, choices, *) {
    global prefs
    updated := prefs.Clone()
    for field, choice in choices
        updated.%field% := keyNames[choice.Value + 1]
    try {
        ValidateBindings(updated, scenes)
        CommitPreferences(updated)
    } catch Error as err {
        MsgBox(err.Message, "Горячие клавиши", "Icon! Owner" . dialog.Hwnd)
        return
    }
    prefs := updated
    RegisterBindings()
    CloseSettings(dialog)
}

CloseSettings(dialog) {
    global settingsOpen
    app.Opt("-Disabled")
    dialog.Destroy()
    settingsOpen := false
}

SavePausePreference(*) {
    global prefs
    updated := prefs.Clone()
    updated.FromPause := fromPause.Value
    try {
        CommitPreferences(updated)
        prefs := updated
    } catch Error as err {
        fromPause.Value := prefs.FromPause
        status.Text := "Не удалось сохранить настройку. " . err.Message
    }
}

PlaySelected(*) {
    if selected
        PlaySaved(selected)
    else
        ShowMenu()
}

PlaySaved(index, *) {
    scene := scenes[index]
    PlayScene(scene.Body)
}

ShowMenu(*) {
    global gameWindow
    if playing || settingsOpen
        return
    active := WinExist("A")
    if IsGame(active)
        gameWindow := active
    app.Show()
}

CloseApp(*) {
    if playing {
        RequestStop()
        return
    }
    if !settingsOpen && CanLeaveDraft()
        ExitApp()
    return true
}

UpdateList() {
    sceneList.Delete()
    for scene in scenes
        sceneList.Add([scene.Name])
}

LoadEditor(index) {
    global selected
    selected := index
    sceneList.Choose(index)
    nameEdit.Value := index ? scenes[index].Name : ""
    bodyEdit.Text := index ? StrReplace(scenes[index].Body, "`n", "`r`n") : ""
    sceneKey.Choose(KeyIndex(index ? scenes[index].Key : ""))
    UpdateButtons()
}

ToggleManualLine(*) {
    hwnd := bodyEdit.Hwnd
    ; RichEdit selection positions count each paragraph break as one character.
    selection := Buffer(8)
    SendMessage(0x434, 0, selection.Ptr, hwnd)  ; EM_EXGETSEL
    caret := NumGet(selection, 0, "Int")
    start := 0
    for line in StrSplit(NormalizeBody(bodyEdit.Text), "`n") {
        if caret <= start + StrLen(line) {
            if Trim(line, " `t") = ""
                break
            removeMark := SubStr(line, 1, StrLen(manualMark)) = manualMark
            NumPut("Int", start, "Int", start + (removeMark ? StrLen(manualMark) : 0), selection)
            SendMessage(0x437, 0, selection.Ptr, hwnd)  ; EM_EXSETSEL
            replacement := removeMark ? "" : manualMark
            SendMessage(0xC2, 1, StrPtr(replacement), hwnd)  ; EM_REPLACESEL
            caret := removeMark ? Max(start, caret - StrLen(manualMark)) : caret + StrLen(manualMark)
            bodyEdit.Focus()
            NumPut("Int", caret, "Int", caret, selection)
            SendMessage(0x437, 0, selection.Ptr, hwnd)
            UpdateButtons()
            return
        }
        start += StrLen(line) + 1
    }
    bodyEdit.Focus()
}

OnEditorCommand(wParam, lParam, *) {
    if IsSet(sceneKey) && lParam = bodyEdit.Hwnd && (wParam >> 16) = 0x300  ; EN_CHANGE
        UpdateButtons()
}

HasDraft() {
    if selected {
        scene := scenes[selected]
        return !(nameEdit.Value == scene.Name && NormalizeBody(bodyEdit.Text) == scene.Body
            && keyNames[sceneKey.Value] = scene.Key)
    }
    return nameEdit.Value != "" || bodyEdit.Text != "" || sceneKey.Value != 1
}

UpdateButtons() {
    saveBtn.Enabled := !playing && HasDraft()
    deleteBtn.Enabled := !playing && selected != 0
    playBtn.Enabled := !playing && Trim(bodyEdit.Text, " `t`r`n") != ""
}

SetIdleStatus() {
    status.Text := scenes.Length
        ? "Перед запуском проверьте, соответствует ли галочка «Minecraft открыт на меню Esc» состоянию игры."
        : "Список пуст. Введите название и строки отыгровки, затем нажмите «Сохранить»."
}

CanLeaveDraft() {
    if !HasDraft()
        return true
    answer := MsgBox("Сохранить изменения в отыгровке?", "Отыгровки гражданина",
        "YesNoCancel Icon? Default1 Owner" . app.Hwnd)
    if answer = "Yes"
        return SaveScene()
    return answer = "No"
}

OnSelect(*) {
    target := sceneList.Value
    if !target || target = selected
        return
    if CanLeaveDraft() {
        LoadEditor(target)
        SetIdleStatus()
    } else {
        sceneList.Choose(selected)
    }
}

NewScene(*) {
    if !CanLeaveDraft()
        return
    LoadEditor(0)
    status.Text := "Новая отыгровка. Введите название и строки для чата."
    nameEdit.Focus()
}

SaveScene(*) {
    global scenes
    name := Trim(nameEdit.Value, " `t")
    body := NormalizeBody(bodyEdit.Text)
    if name = "" || !ChatLines(body).Length {
        MsgBox("Введите название и хотя бы одну строку для чата.", "Отыгровки гражданина",
            "Icon! Owner" . app.Hwnd)
        return false
    }

    updated := scenes.Clone()
    index := selected
    scene := {Name: name, Body: body, Key: keyNames[sceneKey.Value]}
    if index {
        updated[index] := scene
    } else {
        updated.Push(scene)
        index := updated.Length
    }
    try {
        ValidateBindings(prefs, updated)
    } catch Error as err {
        MsgBox(err.Message, "Отыгровки гражданина", "Icon! Owner" . app.Hwnd)
        return false
    }
    if !CommitScenes(updated)
        return false
    scenes := updated
    RegisterBindings()
    UpdateList()
    LoadEditor(index)
    status.Text := "Сохранено — " . name
    return true
}

DeleteScene(*) {
    global scenes
    if !selected
        return
    answer := MsgBox("Удалить отыгровку «" . scenes[selected].Name . "»?", "Отыгровки гражданина",
        "YesNo Icon? Default2 Owner" . app.Hwnd)
    if answer != "Yes"
        return
    updated := scenes.Clone()
    updated.RemoveAt(selected)
    if !CommitScenes(updated)
        return
    scenes := updated
    RegisterBindings()
    index := Min(selected, scenes.Length)
    UpdateList()
    LoadEditor(index)
    SetIdleStatus()
}

NormalizeBody(body) {
    return StrReplace(StrReplace(body, "`r`n", "`n"), "`r", "`n")
}

EncodeField(value) {
    return StrReplace(StrReplace(StrReplace(value, "%", "%25"), "`t", "%09"), "`n", "%0A")
}

DecodeField(value) {
    return StrReplace(StrReplace(StrReplace(value, "%0A", "`n"), "%09", "`t"), "%25", "%")
}

LoadScenes() {
    if !FileExist(dataFile)
        return []
    rows := StrSplit(FileRead(dataFile, "UTF-8"), "`n", "`r")
    header := rows.RemoveAt(1)
    if header != "CivilRP 1" && header != "CivilRP 2" && header != "CivilRP 3"
        throw Error("Неизвестный формат файла отыгровок.")
    version := Integer(SubStr(header, -1))
    columnCount := [2, 4, 3][version]
    loaded := []
    for row in rows {
        if row = ""
            continue
        fields := StrSplit(row, "`t")
        if fields.Length != columnCount || fields[1] = "" || fields[2] = ""
            throw Error("Повреждена строка в файле отыгровок.")
        body := DecodeField(fields[2])
        key := ""
        if version = 2 {
            key := fields[4]
            body := ConvertLegacyScene(body, fields[3] = "1")
        } else if version = 3 {
            key := fields[3]
        }
        loaded.Push({Name: DecodeField(fields[1]), Body: body, Key: key})
    }
    return loaded
}

ConvertLegacyScene(body, leaveLast) {
    rows := StrSplit(body, "`n")
    for index, row in rows {
        if InStr(row, "{ник}")
            rows[index] := manualMark . Trim(StrReplace(row, "{ник}"), " `t")
    }
    if leaveLast {
        index := rows.Length
        while index && Trim(rows[index], " `t") = ""
            index -= 1
        if index && SubStr(rows[index], 1, StrLen(manualMark)) != manualMark
            rows[index] := manualMark . rows[index]
    }
    text := ""
    for index, row in rows
        text .= (index = 1 ? "" : "`n") . row
    return text
}

LoadPreferences() {
    if !FileExist(prefsFile)
        return {Menu: "F8", Play: "F10", Stop: "F9", FromPause: 1}
    fields := StrSplit(RTrim(FileRead(prefsFile, "UTF-8"), "`r`n"), "`t")
    if fields.Length != 4 || !(fields[4] = "0" || fields[4] = "1")
        throw Error("Повреждён файл настроек.")
    return {Menu: fields[1], Play: fields[2], Stop: fields[3], FromPause: Integer(fields[4])}
}

CommitPreferences(settings) {
    WriteData(prefsFile, settings.Menu . "`t" . settings.Play . "`t" . settings.Stop . "`t" . settings.FromPause . "`n")
}

CommitScenes(updated) {
    text := "CivilRP 3`n"
    for scene in updated
        text .= EncodeField(scene.Name) . "`t" . EncodeField(scene.Body) . "`t" . scene.Key . "`n"
    try {
        WriteData(dataFile, text)
        return true
    } catch Error as err {
        MsgBox("Не удалось сохранить отыгровки.`n" . err.Message, "Отыгровки гражданина",
            "Iconx Owner" . app.Hwnd)
        return false
    }
}

WriteData(path, text) {
    temp := path . ".tmp"
    try {
        DirCreate(dataDir)
        handle := FileOpen(temp, "w", "UTF-8-RAW")
        try {
            if handle.Write(text) != StrPut(text, "UTF-8") - 1
                throw Error("Запись файла прервалась.")
        } finally {
            handle.Close()
        }
        if !DllCall("MoveFileExW", "Str", temp, "Str", path, "UInt", 0x9, "Int")
            throw OSError()
    } finally {
        if FileExist(temp)
            try FileDelete(temp)
    }
}

IsGame(hwnd) {
    if !hwnd
        return false
    try {
        process := WinGetProcessName("ahk_id " . hwnd)
        if !(process ~= "i)^javaw?\.exe$")
            return false
        className := WinGetClass("ahk_id " . hwnd)
        title := WinGetTitle("ahk_id " . hwnd)
        return className ~= "i)^(GLFW30|LWJGL)$" || InStr(title, "Minecraft")
    } catch TargetError {
        return false
    }
}

FindGame() {
    if IsGame(gameWindow)
        return gameWindow
    found := 0
    for hwnd in WinGetList() {
        if !IsGame(hwnd)
            continue
        if found
            return 0
        found := hwnd
    }
    return found
}

ChatLines(body) {
    lines := []
    for number, raw in StrSplit(NormalizeBody(body), "`n") {
        manual := SubStr(raw, 1, StrLen(manualMark)) = manualMark
        line := Trim(manual ? SubStr(raw, StrLen(manualMark) + 1) : raw, " `t")
        if line = ""
            continue
        if manual && SubStr(line, 1, 1) = "/" && StrLen(line) < 256
            line .= " "
        lines.Push({Text: line, Manual: manual, Number: number})
    }
    return lines
}

PlayScene(body) {
    global playing, stopRequested, gameWindow, manualWindow, manualResult
    if playing || settingsOpen
        return
    lines := ChatLines(body)
    if !lines.Length
        return
    for line in lines {
        if StrLen(line.Text) > 256 {
            status.Text := "Строка №" . line.Number . " длиннее 256 символов."
            app.Show()
            return
        }
    }

    active := WinExist("A")
    if IsGame(active)
        gameWindow := active
    hwnd := FindGame()
    if !hwnd {
        status.Text := "Откройте Minecraft и нажмите " . KeyLabel(prefs.Menu) . " в нужном окне."
        return
    }

    interval := [800, 1500, 2500][delayChoice.Value]
    chatOpen := false
    sent := 0
    playing := true
    stopRequested := false
    UpdateButtons()
    try {
        app.Hide()
        WinActivate("ahk_id " . hwnd)
        if !WinWaitActive("ahk_id " . hwnd, , 2)
            throw Error("Не удалось переключиться в Minecraft.")
        WaitForGame(hwnd, 250)
        if fromPause.Value {
            SendEvent("{Esc}")
            WaitForGame(hwnd, 300)
        }
        for index, line in lines {
            CheckGame(hwnd)
            SendEvent("{sc014}")
            chatOpen := true
            WaitForGame(hwnd, 230)
            if line.Manual {
                manualResult := ""
                manualWindow := hwnd
                chatOpen := false
            }
            PasteLine(hwnd, line.Text)
            if line.Manual {
                status.Text := "Строка №" . line.Number . " в чате. Выбери игрока через Tab и нажми Enter."
                while manualResult = ""
                    WaitForGame(hwnd, 35)
                manualWindow := 0
                if manualResult = "cancelled" {
                    status.Text := "Отыгровка остановлена. Отправлено строк: " . sent . "."
                    return
                }
                CheckGame(hwnd)
            } else {
                SendEvent("{Enter}")
                chatOpen := false
            }
            sent += 1
            if index < lines.Length
                WaitForGame(hwnd, interval)
        }
        status.Text := "Воспроизведение завершено. Отправлено строк: " . sent . "."
    } catch Error as err {
        if chatOpen && WinActive("ahk_id " . hwnd)
            SendEvent("{Esc}")
        status.Text := err.Message . " Отправлено строк: " . sent . " из " . lines.Length . "."
        if !stopRequested && WinActive("ahk_id " . hwnd)
            app.Show()
    } finally {
        manualWindow := 0
        playing := false
        UpdateButtons()
    }
}

PasteLine(hwnd, text) {
    savedClipboard := ClipboardAll()
    sequence := -1
    try {
        A_Clipboard := text
        sequence := DllCall("GetClipboardSequenceNumber", "UInt")
        if !ClipWait(0.5)
            throw Error("Не удалось подготовить текст для вставки.")
        CheckGame(hwnd)
        if sequence != DllCall("GetClipboardSequenceNumber", "UInt")
            throw Error("Буфер обмена изменился во время вставки.")
        SendEvent("{Ctrl down}{sc02F}{Ctrl up}")
        WaitForGame(hwnd, 140)
    } finally {
        if sequence != -1 && sequence = DllCall("GetClipboardSequenceNumber", "UInt")
            try A_Clipboard := savedClipboard
    }
}

FinishManual(result) {
    global manualResult
    if manualResult = ""
        manualResult := result
}

CheckGame(hwnd) {
    if stopRequested
        throw Error("Воспроизведение остановлено.")
    if !WinActive("ahk_id " . hwnd)
        throw Error("Minecraft потерял фокус. Воспроизведение остановлено.")
}

WaitForGame(hwnd, milliseconds) {
    deadline := A_TickCount + milliseconds
    loop {
        CheckGame(hwnd)
        remaining := deadline - A_TickCount
        if remaining <= 0
            return
        Sleep(Min(25, remaining))
    }
}

RequestStop(*) {
    global stopRequested
    stopRequested := true
}
