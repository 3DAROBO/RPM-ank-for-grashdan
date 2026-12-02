#Requires AutoHotkey v2.0
#SingleInstance Ignore

Persistent()
SetKeyDelay(25, 30)
SetWinDelay(50)

appVersion := "4.1.0"
releaseRepo := "3DAROBO/RPM-ank-for-grashdan"
updateTrayLabel := "Проверить обновления"
updateRequest := 0
updateDeadline := 0
updateInteractive := false
updateReleaseUrl := ""
dataDir := A_AppData "\CivilRP"
dataFile := dataDir "\scenes.tsv"
prefsFile := dataDir "\preferences.tsv"
intervals := [800, 1500, 2500]
modifiers := Map("^", "Ctrl", "!", "Alt", "+", "Shift", "#", "Win")
captureOpen := false
draftKey := ""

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

app := Gui(, "Отыгровки гражданина — v" . appVersion)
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
app.AddText("x450 yp+7 w127 h24", "[в чат] — вручную")
sceneKey := app.AddButton("x590 yp-7 w202 h30", "Бинд: без клавиши")
fromPause := app.AddCheckbox("x276 y+10 w516 h24 Checked" . prefs.FromPause,
    "Minecraft открыт на меню Esc")
app.SetFont("s10 norm c13263A")
newBtn := app.AddButton("xm y+14 w112 h34", "Добавить")
deleteBtn := app.AddButton("x+8 yp w112 h34", "Удалить")
saveBtn := app.AddButton("x276 yp w116 h34", "Сохранить")
app.SetFont("s9 norm c455B70")
app.AddText("x405 yp+8 w126 h24", "Интервал отправки")
app.SetFont("s10 norm c13263A")
delayChoice := app.AddDropDownList("x538 yp-6 w84 Choose" . prefs.Delay, ["0,8 с", "1,5 с", "2,5 с"])
playBtn := app.AddButton("x+10 yp-2 w160 h34", "Воспроизвести")
app.SetFont("s9 norm c455B70")
status := app.AddText("xm y+15 w768 h38", "")
settingsBtn := app.AddButton("x640 y24 w152 h34", "Горячие клавиши")
updateBtn := app.AddButton("x454 y24 w174 h34", "Проверить обновления")

sceneList.OnEvent("Change", OnSelect)
nameEdit.OnEvent("Change", (*) => UpdateButtons())
markBtn.OnEvent("Click", ToggleManualLine)
sceneKey.OnEvent("Click", (*) => CaptureKey(app, SetSceneKey, true))
fromPause.OnEvent("Click", SavePlaybackPreference.Bind("FromPause"))
delayChoice.OnEvent("Change", SavePlaybackPreference.Bind("Delay"))
settingsBtn.OnEvent("Click", ShowSettings)
updateBtn.OnEvent("Click", UpdateAction)
OnMessage(0x111, OnEditorCommand)
newBtn.OnEvent("Click", NewScene)
deleteBtn.OnEvent("Click", DeleteScene)
saveBtn.OnEvent("Click", SaveScene)
playBtn.OnEvent("Click", (*) => PlayScene(bodyEdit.Text))
app.OnEvent("Close", HideToTray)
app.OnEvent("Size", OnWindowSize)
A_IconTip := "Отыгровки гражданина"
A_TrayMenu.Delete()
A_TrayMenu.Add("Открыть меню", ShowMenu)
A_TrayMenu.Add("Выход", ExitFromTray)
A_TrayMenu.Insert("2&", updateTrayLabel, UpdateAction)
A_TrayMenu.Default := "Открыть меню"

RegisterBindings()
app.Show("w816 h613")
UpdateList()
LoadEditor(scenes.Length ? 1 : 0)
SetIdleStatus()
SetTimer(CheckForUpdate, -1200)
return

#HotIf manualWindow && WinActive("ahk_id " . manualWindow)
~*$Enter Up::FinishManual("sent")
~*$NumpadEnter Up::FinishManual("sent")
~*$Esc Up::FinishManual("cancelled")
#HotIf

UpdateAction(*) {
    if updateReleaseUrl != "" {
        try {
            Run(updateReleaseUrl)
        } catch Error {
            ShowMenu()
            status.Text := "Не удалось открыть страницу релиза в браузере."
        }
        return
    }
    ShowMenu()
    CheckForUpdate(true)
}

CheckForUpdate(interactive := false) {
    global updateRequest, updateDeadline, updateInteractive
    updateInteractive := updateInteractive || interactive
    if interactive
        status.Text := "Проверяю обновления на GitHub…"
    if updateRequest
        return

    request := 0
    try {
        request := ComObject("Msxml2.XMLHTTP.6.0")
        updateRequest := request
        request.Open("GET", "https://api.github.com/repos/" . releaseRepo . "/releases/latest", true)
        request.SetRequestHeader("Accept", "application/vnd.github+json")
        request.SetRequestHeader("User-Agent", "CivilRP/" . appVersion)
        request.Send()
        updateDeadline := A_TickCount + 15000
        SetTimer(PollRelease, 125)
    } catch Error {
        CompleteUpdate(request, true)
    }
}

PollRelease() {
    request := updateRequest
    try {
        if request.ReadyState = 4 {
            CompleteUpdate(request, false)
            return
        }
        if A_TickCount < updateDeadline
            return
        request.Abort()
    } catch Error {
        CompleteUpdate(request, true)
        return
    }
    CompleteUpdate(request, true)
}

CompleteUpdate(request, failed) {
    global updateRequest, updateInteractive, updateReleaseUrl, updateTrayLabel
    SetTimer(PollRelease, 0)
    interactive := updateInteractive
    updateInteractive := false
    updateRequest := 0

    try {
        if failed
            throw Error("Нет ответа от GitHub.")
        if request.Status != 200
            throw Error("GitHub вернул HTTP " . request.Status . ".")
        release := ReadReleaseTag(request.ResponseText)
    } catch Error as err {
        if interactive
            status.Text := "Проверка обновлений не удалась. " . err.Message
        return
    }

    if !IsVersionNewer(release.Version, appVersion) {
        if interactive
            status.Text := "Установлена актуальная версия v" . appVersion . "."
        return
    }

    updateReleaseUrl := "https://github.com/" . releaseRepo . "/releases/tag/" . release.Tag
    label := "Открыть обновление " . release.Tag
    A_TrayMenu.Rename(updateTrayLabel, label)
    updateTrayLabel := label
    updateBtn.Text := label
    if interactive {
        status.Text := "Доступна версия " . release.Tag . ". Нажмите «" . label . "», чтобы открыть GitHub."
    } else {
        TrayTip("Доступна версия " . release.Tag . ". Страница загрузки находится в меню значка.", "CivilRP")
    }
}

ReadReleaseTag(response) {
    if !RegExMatch(response, '"tag_name"\s*:\s*"(v?((?:0|[1-9][0-9]{0,8})\.(?:0|[1-9][0-9]{0,8})\.(?:0|[1-9][0-9]{0,8})))"', &match)
        throw Error("В ответе GitHub нет номера стабильной версии.")
    return {Tag: match[1], Version: match[2]}
}

IsVersionNewer(latest, current) {
    installed := StrSplit(current, ".")
    for index, part in StrSplit(latest, ".") {
        difference := Integer(part) - Integer(installed[index])
        if difference
            return difference > 0
    }
    return false
}

GameHotkeys(*) {
    return !playing && !settingsOpen && !captureOpen && IsGame(WinExist("A"))
}

StopHotkey(*) {
    return playing
}

KeyLabel(key) {
    if key = ""
        return "Без клавиши"
    if !RegExMatch(key, "^([\^!+#]*)(.+)$", &parts)
        return key
    label := ""
    for symbol in StrSplit(parts[1])
        label .= modifiers[symbol] . "+"
    name := GetKeyName(parts[2])
    return label . (name != "" ? name : parts[2])
}

CaptureKey(owner, applyKey, canClear := false, *) {
    global captureOpen
    if captureOpen
        return
    captureOpen := true
    dialog := Gui("+Owner" . owner.Hwnd . " -MinimizeBox -MaximizeBox", "Назначить клавишу")
    dialog.SetFont("s10", "Segoe UI")
    dialog.AddText("w365 h46", "Нажми клавишу или сочетание: до трёх Ctrl, Alt, Shift, Win плюс основная клавиша.")
    hint := dialog.AddText("xm w365 h28", "Ожидание нажатия…")
    dialog.AddButton("xm y+6 w100", "Отмена").OnEvent("Click", (*) => CancelCapture())
    if canClear
        dialog.AddButton("x+8 yp w125", "Убрать бинд").OnEvent("Click", (*) => ClearCapture())
    dialog.OnEvent("Close", (*) => CancelCapture())
    hook := InputHook("L0 T15")
    hook.KeyOpt("{All}", "NS")
    state := {Dialog: dialog, Hint: hint, Held: Map(), Key: "", Apply: false}
    hook.OnKeyDown := CaptureDown.Bind(state)
    hook.OnKeyUp := CaptureUp.Bind(state)
    focusTimer := CheckCaptureFocus.Bind(state, hook)
    hook.OnEnd := CaptureEnded.Bind(owner, state, applyKey, focusTimer)
    owner.Opt("+Disabled")
    dialog.Show()
    hook.Start()
    SetTimer(focusTimer, 75)

    CancelCapture() {
        state.Apply := false
        hook.Stop()
    }

    ClearCapture() {
        state.Key := ""
        state.Apply := true
        hook.Stop()
    }
}

CaptureDown(state, hook, vk, sc) {
    if !WinActive("ahk_id " . state.Dialog.Hwnd) {
        state.Apply := false
        hook.Stop()
        return
    }
    if state.Held.Has(vk)
        return
    symbol := KeyModifier(vk)
    state.Held[vk] := symbol
    if symbol != "" || state.Apply
        return

    prefix := ""
    for modifier in ["^", "!", "+", "#"] {
        for vk, held in state.Held {
            if held = modifier {
                prefix .= modifier
                break
            }
        }
    }
    if state.Held.Count > 4 || StrLen(prefix) > 3 || (!sc && !(vk >= 0x30 && vk <= 0x39) && !(vk >= 0x41 && vk <= 0x5A)) {
        state.Hint.Text := "Используй сочетание из двух, трёх или четырёх клавиш."
        return
    }
    if (vk >= 0x30 && vk <= 0x39) || (vk >= 0x41 && vk <= 0x5A)
        name := Chr(vk)
    else if vk >= 0x70 && vk <= 0x87
        name := "F" . (vk - 0x6F)
    else
        name := Format("sc{:03X}", sc)
    state.Key := prefix . name
    state.Apply := true
    state.Hint.Text := KeyLabel(state.Key) . " — отпусти клавиши"
}

CaptureUp(state, hook, vk, sc) {
    if state.Held.Has(vk)
        state.Held.Delete(vk)
    if state.Apply && !state.Held.Count
        hook.Stop()
}

CheckCaptureFocus(state, hook) {
    if !WinActive("ahk_id " . state.Dialog.Hwnd) {
        state.Apply := false
        hook.Stop()
    }
}

CaptureEnded(owner, state, applyKey, focusTimer, hook) {
    global captureOpen
    SetTimer(focusTimer, 0)
    owner.Opt("-Disabled")
    state.Dialog.Destroy()
    captureOpen := false
    if state.Apply && hook.EndReason = "Stopped"
        applyKey.Call(state.Key)
}

KeyModifier(vk) {
    static modifierKeys := Map(0x10, "+", 0xA0, "+", 0xA1, "+", 0x11, "^", 0xA2, "^", 0xA3, "^",
        0x12, "!", 0xA4, "!", 0xA5, "!", 0x5B, "#", 0x5C, "#")
    return modifierKeys.Has(vk) ? modifierKeys[vk] : ""
}

SetSceneKey(key) {
    global draftKey
    draftKey := key
    sceneKey.Text := "Бинд: " . (key = "" ? "без клавиши" : KeyLabel(key))
    UpdateButtons()
}

SetKeyChoice(choices, field, button, key) {
    choices[field] := key
    button.Text := KeyLabel(key)
}

ValidateBindings(settings, library) {
    used := Map()
    used.CaseSense := "Off"
    for binding in [[settings.Menu, "Открыть меню"], [settings.Play, "Воспроизвести выбранное"],
        [settings.Stop, "Остановить"]] {
        ValidateKey(binding[1], binding[2], used, binding[2] = "Остановить")
    }
    for scene in library {
        if scene.Key != ""
            ValidateKey(scene.Key, scene.Name, used)
    }
}

ValidateKey(key, title, used, isStop := false) {
    if !RegExMatch(key, "i)^(\^?!?\+?#?)([A-Z0-9]|F(?:[1-9]|1[0-9]|2[0-4])|sc[0-9A-F]{3})$", &parts)
        || StrLen(parts[1]) > 3 || parts[2] = "sc000"
        throw Error("Выберите допустимую клавишу для «" . title . "».")
    if isStop && (parts[2] = "sc001" || parts[2] = "sc01C" || parts[2] = "sc11C")
        throw Error("Для остановки выберите клавишу, отличную от Esc и Enter.")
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
    choices := Map()
    for row in [["Menu", "Открыть меню"], ["Play", "Воспроизвести выбранное"], ["Stop", "Остановить"]] {
        field := row[1]
        dialog.AddText("xm w220 h27", row[2])
        choices[field] := prefs.%field%
        button := dialog.AddButton("x+12 yp w190 h27", KeyLabel(choices[field]))
        button.OnEvent("Click", CaptureKey.Bind(dialog, SetKeyChoice.Bind(choices, field, button), false))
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
    for field, key in choices
        updated.%field% := key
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

SavePlaybackPreference(field, control, *) {
    global prefs
    updated := prefs.Clone()
    updated.%field% := control.Value
    try {
        CommitPreferences(updated)
        prefs := updated
    } catch Error as err {
        control.Value := prefs.%field%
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
    if playing || settingsOpen || captureOpen
        return
    active := WinExist("A")
    if IsGame(active)
        gameWindow := active
    app.Show("Restore")
}

HideToTray(*) {
    app.Hide()
    return true
}

OnWindowSize(window, minMax, *) {
    if minMax = -1
        window.Hide()
}

ExitFromTray(*) {
    if playing {
        RequestStop()
        return
    }
    if settingsOpen || captureOpen
        return
    if HasDraft()
        app.Show("Restore")
    if CanLeaveDraft()
        ExitApp()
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
    SetSceneKey(index ? scenes[index].Key : "")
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
            && draftKey = scene.Key)
    }
    return nameEdit.Value != "" || bodyEdit.Text != "" || draftKey != ""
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
    scene := {Name: name, Body: body, Key: draftKey}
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
        return {Menu: "F8", Play: "F10", Stop: "F9", FromPause: 1, Delay: 2}
    fields := StrSplit(RTrim(FileRead(prefsFile, "UTF-8"), "`r`n"), "`t")
    if (fields.Length != 4 && fields.Length != 5) || !(fields[4] = "0" || fields[4] = "1")
        throw Error("Повреждён файл настроек.")
    delay := fields.Length = 5 ? Integer(fields[5]) : 2
    if delay < 1 || delay > intervals.Length
        throw Error("Недопустимый интервал отправки.")
    return {Menu: fields[1], Play: fields[2], Stop: fields[3], FromPause: Integer(fields[4]), Delay: delay}
}

CommitPreferences(settings) {
    WriteData(prefsFile, settings.Menu . "`t" . settings.Play . "`t" . settings.Stop . "`t" . settings.FromPause . "`t" . settings.Delay . "`n")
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
    if playing || settingsOpen || captureOpen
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

    interval := intervals[prefs.Delay]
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
