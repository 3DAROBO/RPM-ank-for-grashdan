#Requires AutoHotkey v2.0
#SingleInstance Ignore

Persistent()
SetKeyDelay(25, 30)
SetWinDelay(50)

appVersion := "4.5.0"
if A_IsCompiled && A_Args.Length && A_Args[1] = "--civilrp-apply"
    ApplyStagedUpdate()
updateBoot := ReadUpdateBoot()
releaseRepo := "3DAROBO/RPM-ank-for-grashdan"
updateTrayLabel := "Проверить обновления"
updateRequest := 0
updateDeadline := 0
updateInteractive := false
updateReleaseUrl := ""
updateMode := ""
availableUpdate := 0
stagedUpdate := ""
autoUpdateLabel := "Устанавливать обновления автоматически"
section := "scenes"
palette := 0
buttonStyles := Map()
dataDir := A_AppData "\CivilRP"
dataFile := dataDir "\scenes.tsv"
prefsFile := dataDir "\preferences.tsv"
intervals := [800, 1500, 2500]  ; milliseconds
modifiers := Map("^", "Ctrl", "!", "Alt", "+", "Shift", "#", "Win")
captureOpen := false
draftKey := ""

folders := [{Name: "Без папки", Key: ""}]
currentFolder := 1
visibleScenes := []
quick := 0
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

app := Gui("+Resize +MinSize900x620", "CivilRP — v" . appVersion)
app.SetFont("s10", "Segoe UI")
sidebar := app.AddText("x0 y0 w204 h660")
app.SetFont("s23 w700", "Segoe UI")
brand := app.AddText("x20 y20 w164 h49", "CivilRP")
app.SetFont("s9 norm", "Segoe UI")
sideVersion := app.AddText("x22 y75 w160 h23", "Minecraft Java  /  v" . appVersion)
app.SetFont("s10 norm", "Segoe UI")
scenesNav := AddStyledButton("x16 y118 w172 h42", "Отыгровки", "scenes")
settingsBtn := AddStyledButton("x16 y168 w172 h42", "Горячие клавиши")
optionsNav := AddStyledButton("x16 y218 w172 h42", "Параметры", "options")
aboutNav := AddStyledButton("x16 y268 w172 h42", "О программе", "about")
updateBtn := AddStyledButton("x16 y568 w172 h39", "Проверить обновления")
app.SetFont("s9 norm", "Segoe UI")
updateStatus := app.AddText("x20 y615 w164 h42", "")

app.SetFont("s21 w650", "Segoe UI")
sectionTitle := app.AddText("x226 y20 w420 h44", "Отыгровки")
app.SetFont("s10 norm", "Segoe UI")
delayLink := AddStyledButton("x830 y25 w198 h38", "Интервал  ·  " . SecondsText(prefs.Delay) . " с")
delayLink.OnEvent("Click", (*) => ShowSection("options"))
shortcutHint := app.AddText("x227 y75 w792 h23", "")
app.SetFont("s11 w650", "Segoe UI")
libraryTitle := app.AddText("x226 y118 w222 h26", "Папка")
nameLabel := app.AddText("x472 y118 w375 h26", "Название")
app.SetFont("s10 norm", "Segoe UI")
folderBtn := AddStyledButton("x226 y150 w222 h34", "")
folderBtn.OnEvent("Click", FolderMenu)
createFolder := AddStyledButton("x226 y190 w106 h32", "+ Папка")
editFolder := AddStyledButton("x340 y190 w108 h32", "Настроить")
createFolder.OnEvent("Click", FolderDialog.Bind(true))
editFolder.OnEvent("Click", FolderDialog.Bind(false))
moveBtn := AddStyledButton("x226 y582 w222 h35", "Перенести в папку…")
moveBtn.OnEvent("Click", MoveMenu)
sceneList := app.AddListBox("x226 y232 w222 h296")
nameEdit := app.AddEdit("x472 y150 w556 h30")
bodyLabel := app.AddText("x472 y192 w390 h23", "Текст для игрового чата")
DllCall("LoadLibraryW", "Str", "Msftedit.dll", "Ptr")
bodyEdit := app.AddCustom("ClassRICHEDIT50W x472 y220 w556 h254 +0x00A11044")
SendMessage(0x445, 0, 1, bodyEdit.Hwnd)
app.SetFont("s9 norm", "Segoe UI")
lineHint := app.AddText("x472 y481 w556 h42", "Выберите строку и нажмите «В чат / Авто», чтобы изменить способ отправки.")
app.SetFont("s10 norm", "Segoe UI")
markBtn := AddStyledButton("x472 y521 w148 h35", "В чат / Авто")
sceneKey := AddStyledButton("x824 y521 w204 h35", "Бинд: без клавиши")
newBtn := AddStyledButton("x226 y540 w106 h37", "+ Добавить")
deleteBtn := AddStyledButton("x342 y540 w106 h37", "Удалить")
saveBtn := AddStyledButton("x472 y578 w120 h39", "Сохранить")
playBtn := AddStyledButton("x850 y578 w178 h39", "Воспроизвести", "primary")
app.SetFont("s9 norm", "Segoe UI")
status := app.AddText("x226 y627 w802 h29", "")

app.SetFont("s12 w650", "Segoe UI")
playOptionsLabel := app.AddText("x226 y94 w600 h27", "Интервал отправки")
app.SetFont("s10 norm", "Segoe UI")
intervalLabel := app.AddText("x226 y128 w640 h24", "Пауза между строками отыгровки. Выберите готовое время или введите своё.")
app.SetFont("s11 w600", "Segoe UI")
delayInput := app.AddEdit("x226 y218 w122 h35 Center", SecondsText(prefs.Delay))
app.SetFont("s10 norm", "Segoe UI")
secondsLabel := app.AddText("x360 y226 w80 h26", "секунд")
applyDelay := AddStyledButton("x456 y216 w144 h39", "Применить", "primary")
applyDelay.OnEvent("Click", ApplyDelayInput)
delayNote := app.AddText("x226 y268 w640 h26", "От 0 до 3600 секунд. Например, 1,25 или 3.")
delayInput.OnEvent("Change", DelayEdited)
app.SetFont("s12 w650", "Segoe UI")
pauseTitle := app.AddText("x226 y322 w600 h26", "Запуск в Minecraft")
themeLabel := app.AddText("x226 y430 w360 h25", "Внешний вид")
updatesLabel := app.AddText("x226 y534 w360 h25", "Обновления")
app.SetFont("s10 norm", "Segoe UI")
fromPause := app.AddCheckbox("x226 y358 w480 h29 Checked" . prefs.FromPause, "Закрывать меню Esc перед отправкой")
themeBtn := AddStyledButton("x226 y464 w196 h39", "")
autoUpdates := app.AddCheckbox("x226 y566 w540 h29 Checked" . (A_IsCompiled && prefs.AutoUpdate),
    "Устанавливать обновления автоматически")
autoUpdates.Enabled := A_IsCompiled
separators := []
for y in [302, 405, 518]
    separators.Push(app.AddText("x226 y" . y . " w802 h1"))

app.SetFont("s17 w650", "Segoe UI")
aboutHeading := app.AddText("x226 y121 w480 h36", "CivilRP v" . appVersion)
app.SetFont("s11 norm", "Segoe UI")
aboutText := app.AddText("x226 y172 w620 h64",
    "Редактор отыгровок для Minecraft Java Edition.`nКрестик сворачивает программу в трей.")
app.SetFont("s10 norm", "Segoe UI")
aboutLink := AddStyledButton("x226 y259 w210 h40", "Открыть GitHub")
intervalButtons := []
for index, ms in intervals {
    option := AddStyledButton("x" . (226 + (index - 1) * 128) . " y164 w118 h36", SecondsText(ms) . " с", "delay-" . ms)
    option.OnEvent("Click", SaveInterval.Bind(ms))
    intervalButtons.Push(option)
}

sectionControls := Map(
    "scenes", [delayLink, folderBtn, createFolder, editFolder, moveBtn, libraryTitle, nameLabel, bodyLabel, sceneList, nameEdit, bodyEdit, lineHint, markBtn, sceneKey,
        newBtn, deleteBtn, saveBtn, playBtn, status, shortcutHint],
    "options", [delayInput, secondsLabel, applyDelay, delayNote, pauseTitle, themeLabel, themeBtn, playOptionsLabel, intervalLabel, fromPause, updatesLabel, autoUpdates, intervalButtons[1], intervalButtons[2], intervalButtons[3], separators*],
    "about", [aboutHeading, aboutText, aboutLink])
mainLabels := [pauseTitle, secondsLabel, sectionTitle, libraryTitle, nameLabel, bodyLabel, themeLabel, playOptionsLabel,
    updatesLabel, aboutHeading, aboutText]
mutedLabels := [intervalLabel, delayNote, shortcutHint, lineHint, status]
scenesNav.OnEvent("Click", (*) => ShowSection("scenes"))
optionsNav.OnEvent("Click", (*) => ShowSection("options"))
aboutNav.OnEvent("Click", (*) => ShowSection("about"))
themeBtn.OnEvent("Click", ToggleTheme)
aboutLink.OnEvent("Click", (*) => Run("https://github.com/" . releaseRepo))
OnMessage(0x002B, DrawStyledButton)

sceneList.OnEvent("Change", OnSelect)
nameEdit.OnEvent("Change", (*) => UpdateButtons())
markBtn.OnEvent("Click", ToggleManualLine)
sceneKey.OnEvent("Click", (*) => CaptureKey(app, SetSceneKey, true))
fromPause.OnEvent("Click", SavePlaybackPreference.Bind("FromPause"))
settingsBtn.OnEvent("Click", ShowSettings)
updateBtn.OnEvent("Click", UpdateAction)
autoUpdates.OnEvent("Click", ToggleAutoUpdate)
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
if A_IsCompiled {
    A_TrayMenu.Insert("3&", autoUpdateLabel, ToggleAutoUpdate)
    RefreshAutoUpdateOption()
}
A_TrayMenu.Default := "Открыть меню"

ApplyTheme()
ShowSection("scenes")
RegisterBindings()
app.Show("w1052 h660" . (updateBoot.Hidden ? " Hide" : ""))
RedrawTheme()
ShowFolder(scenes.Length ? scenes[1].Folder : 1)
SetIdleStatus()
OnExit(RemoveUnusedUpdate)
if updateBoot.Helper {
    if !updateBoot.SkipCheck
        try FileAppend("ready", UpdateReadyPath(A_ScriptFullPath, updateBoot.Helper))
    SetTimer(CleanUpdateStage, 500)
}
if updateBoot.SkipCheck
    updateStatus.Text := "Обновление не установлено. Можно скачать его вручную."
else {
    SetTimer(CheckForUpdate, -1200)
    SetTimer(() => CheckForUpdate(), 6 * 60 * 60 * 1000)
}
return

#HotIf section = "options" && WinActive("ahk_id " . app.Hwnd) && DllCall("GetFocus", "Ptr") = delayInput.Hwnd
Enter::ApplyDelayInput()
NumpadEnter::ApplyDelayInput()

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
            updateStatus.Text := "Не удалось открыть страницу релиза."
        }
        return
    }
    ShowMenu()
    CheckForUpdate(true)
}

ToggleAutoUpdate(*) {
    global prefs
    updated := prefs.Clone()
    updated.AutoUpdate := !prefs.AutoUpdate
    try {
        CommitPreferences(updated)
        prefs := updated
    } catch Error {
        updateStatus.Text := "Не удалось сохранить настройку."
    }
    RefreshAutoUpdateOption()
    if prefs.AutoUpdate && availableUpdate && !stagedUpdate
        DownloadUpdate()
}

RefreshAutoUpdateOption() {
    autoUpdates.Value := prefs.AutoUpdate
    if prefs.AutoUpdate
        A_TrayMenu.Check(autoUpdateLabel)
    else
        A_TrayMenu.Uncheck(autoUpdateLabel)
}

CheckForUpdate(interactive := false) {
    global updateInteractive
    if !updateRequest || updateMode = "check"
        updateInteractive := updateInteractive || interactive
    if updateRequest
        return
    if interactive
        updateStatus.Text := "Проверяю GitHub…"
    StartUpdateRequest("https://api.github.com/repos/" . releaseRepo . "/releases/latest", "check")
}

StartUpdateRequest(url, mode) {
    global updateRequest, updateDeadline, updateMode
    updateMode := mode
    request := 0
    try {
        request := ComObject("Msxml2.XMLHTTP.6.0")
        updateRequest := request
        request.Open("GET", url, true)
        request.SetRequestHeader("User-Agent", "CivilRP/" . appVersion)
        if mode = "check"
            request.SetRequestHeader("Accept", "application/vnd.github+json")
        request.Send()
        updateDeadline := A_TickCount + 30000
        SetTimer(PollUpdateRequest, 125)
    } catch Error {
        FinishUpdateRequest(request, true)
    }
}

PollUpdateRequest() {
    request := updateRequest
    try {
        if request.ReadyState != 4 {
            if A_TickCount < updateDeadline
                return
            request.Abort()
            FinishUpdateRequest(request, true)
            return
        }
    } catch Error {
        FinishUpdateRequest(request, true)
        return
    }
    FinishUpdateRequest(request, false)
}

FinishUpdateRequest(request, failed) {
    global updateRequest, updateInteractive, updateMode
    SetTimer(PollUpdateRequest, 0)
    mode := updateMode
    interactive := updateInteractive
    updateMode := ""
    updateRequest := 0
    updateInteractive := false

    try {
        if failed
            throw Error("Нет ответа от GitHub.")
        if request.Status != 200
            throw Error("GitHub вернул HTTP " . request.Status . ".")
        if mode = "download"
            StageUpdate(request.ResponseBody)
        else
            AcceptRelease(request.ResponseText, interactive)
    } catch Error as err {
        if interactive || mode = "download"
            updateStatus.Text := mode = "download"
                ? "Обновление не установлено. Можно скачать его вручную."
                : "Проверка не удалась. " . err.Message
    }
}

AcceptRelease(response, interactive) {
    global updateReleaseUrl, updateTrayLabel, availableUpdate
    release := ReadReleaseTag(response)
    if !IsVersionNewer(release.Version, appVersion) {
        if interactive
            updateStatus.Text := "Установлена актуальная версия v" . appVersion . "."
        return
    }

    updateReleaseUrl := "https://github.com/" . releaseRepo . "/releases/tag/" . release.Tag
    label := "Открыть обновление " . release.Tag
    if updateTrayLabel != label {
        A_TrayMenu.Rename(updateTrayLabel, label)
        updateTrayLabel := label
        updateBtn.Text := label
    }
    updateStatus.Text := "Доступна версия " . release.Tag . "."
    if RegExMatch(response, "CivilRP-Update: ([0-9a-f]{40}) ([0-9a-f]{64})(?![0-9a-f])", &manifest) {
        availableUpdate := {Commit: manifest[1], Hash: manifest[2], Tag: release.Tag}
        if A_IsCompiled && prefs.AutoUpdate {
            DownloadUpdate()
            return
        }
    }
    if !interactive
        TrayTip("Доступна версия " . release.Tag . ". Страница загрузки находится в меню значка.", "CivilRP")
}

DownloadUpdate() {
    if !A_IsCompiled || !prefs.AutoUpdate || !availableUpdate || updateRequest || stagedUpdate
        return
    updateStatus.Text := "Загружаю CivilRP " . availableUpdate.Tag . "…"
    StartUpdateRequest("https://raw.githubusercontent.com/" . releaseRepo . "/" . availableUpdate.Commit . "/CivilRP.exe",
        "download")
}

StageUpdate(body) {
    global stagedUpdate
    if !prefs.AutoUpdate
        return
    file := A_ScriptFullPath . ".update-" . ProcessExist() . ".exe"
    try {
        SaveVerifiedUpdate(body, availableUpdate.Hash, file)
    } catch Error {
        try FileDelete(file)
        throw
    }
    stagedUpdate := file
    updateStatus.Text := "Обновление готово. Жду завершения работы в редакторе."
    SetTimer(InstallWhenIdle, 1000)
}

SaveVerifiedUpdate(body, expected, path) {
    if ComObjType(body) != 0x2011
        throw Error("GitHub не вернул файл обновления.")
    array := ComObjValue(body)
    if DllCall("OleAut32\SafeArrayGetLBound", "Ptr", array, "UInt", 1, "Int*", &lower := 0, "Int")
        || DllCall("OleAut32\SafeArrayGetUBound", "Ptr", array, "UInt", 1, "Int*", &upper := 0, "Int")
        throw Error("Не удалось прочитать файл обновления.")
    length := upper - lower + 1
    if length < 65536 || length > 16 * 1024 * 1024
        throw Error("Недопустимый размер обновления.")
    if DllCall("OleAut32\SafeArrayAccessData", "Ptr", array, "Ptr*", &bytes := 0, "Int")
        throw Error("Не удалось прочитать файл обновления.")
    try {
        if NumGet(bytes, "UShort") != 0x5A4D || Sha256(bytes, length) != expected
            throw Error("Файл обновления не прошёл проверку SHA-256.")
        handle := FileOpen(path, "w")
        try {
            if handle.RawWrite(bytes, length) != length
                throw Error("Не удалось записать файл обновления.")
        } finally {
            handle.Close()
        }
    } finally {
        DllCall("OleAut32\SafeArrayUnaccessData", "Ptr", array, "Int")
    }
}

Sha256(bytes, length) {
    digest := Buffer(32)
    digestLength := digest.Size
    if !DllCall("Crypt32\CryptHashCertificate2", "WStr", "SHA256", "UInt", 0, "Ptr", 0,
        "Ptr", bytes, "UInt", length, "Ptr", digest, "UInt*", &digestLength, "Int") || digestLength != 32
        throw OSError()
    hex := ""
    Loop digestLength
        hex .= Format("{:02x}", NumGet(digest, A_Index - 1, "UChar"))
    return hex
}

InstallWhenIdle() {
    global stagedUpdate
    Critical("On")
    if !prefs.AutoUpdate {
        SetTimer(InstallWhenIdle, 0)
        try FileDelete(stagedUpdate)
        stagedUpdate := ""
        updateStatus.Text := "Автоматическая установка отключена."
        return
    }
    if quick || playing || settingsOpen || captureOpen || ParseDelay(delayInput.Value) != prefs.Delay || HasDraft() || WinExist("ahk_class #32770 ahk_pid " . ProcessExist())
        return

    SetTimer(InstallWhenIdle, 0)
    try {
        mode := WinActive("ahk_id " . app.Hwnd) ? "show" : "hide"
        Run(QuotedPath(stagedUpdate) . " --civilrp-apply " . ProcessExist() . " " . mode)
        stagedUpdate := ""
        ExitApp()
    } catch Error {
        try FileDelete(stagedUpdate)
        stagedUpdate := ""
        updateStatus.Text := "Обновление не установлено. Можно скачать его вручную."
    }
}

RemoveUnusedUpdate(*) {
    if stagedUpdate
        try FileDelete(stagedUpdate)
}

QuotedPath(path) {
    return '"' . path . '"'
}

ReadUpdateBoot() {
    boot := {Helper: 0, Parent: 0, Hidden: false, SkipCheck: false}
    if A_Args.Length = 4 && (A_Args[1] = "--civilrp-finish" || A_Args[1] = "--civilrp-skip-update")
        && A_Args[2] ~= "^[1-9][0-9]{0,9}$" && A_Args[3] ~= "^[1-9][0-9]{0,9}$" {
        boot.Helper := Integer(A_Args[2])
        boot.Parent := Integer(A_Args[3])
        boot.Hidden := A_Args[4] = "hide"
        boot.SkipCheck := A_Args[1] = "--civilrp-skip-update"
    }
    return boot
}

UpdateReadyPath(target, helperPid) {
    return target . ".ready-" . helperPid
}

CleanUpdateStage() {
    if ProcessExist(updateBoot.Helper)
        return
    SetTimer(CleanUpdateStage, 0)
    try FileDelete(A_ScriptFullPath . ".update-" . updateBoot.Parent . ".exe")
}

ApplyStagedUpdate() {
    if A_Args.Length != 3 || !(A_Args[2] ~= "^[1-9][0-9]{0,9}$")
        || !(A_Args[3] = "show" || A_Args[3] = "hide")
        || !RegExMatch(A_ScriptFullPath, "i)^(.*\.exe)\.update-([1-9][0-9]{0,9})\.exe$", &name)
        || name[2] != A_Args[2]
        ExitApp(1)

    target := name[1]
    parentPid := Integer(A_Args[2])
    if ProcessWaitClose(parentPid, 15)
        ExitApp(1)
    helperPid := ProcessExist()
    backup := target . ".backup-" . helperPid
    replacement := target . ".swap-" . helperPid
    readyFile := UpdateReadyPath(target, helperPid)
    launchedPid := 0
    replaced := false
    try {
        FileCopy(target, backup)
        FileCopy(A_ScriptFullPath, replacement)
        ReplaceUpdateFile(replacement, target)
        replaced := true
        Run(QuotedPath(target) . " --civilrp-finish " . helperPid . " " . parentPid . " " . A_Args[3], , , &launchedPid)
        deadline := A_TickCount + 12000
        while !FileExist(readyFile) {
            if !ProcessExist(launchedPid) || A_TickCount >= deadline
                throw Error("Новая версия не запустилась.")
            Sleep(100)
        }
        try FileDelete(backup)
        try FileDelete(readyFile)
    } catch Error {
        try {
            if replaced {
                if launchedPid && ProcessExist(launchedPid) {
                    ProcessClose(launchedPid)
                    ProcessWaitClose(launchedPid, 5)
                }
                ReplaceUpdateFile(backup, target)
            }
            if !replaced && FileExist(backup)
                try FileDelete(backup)
            Run(QuotedPath(target) . " --civilrp-skip-update " . helperPid . " " . parentPid . " " . A_Args[3])
        } catch Error as err {
            MsgBox("Обновление прервано. Резервная копия находится рядом с CivilRP.exe.`n" . err.Message,
                "CivilRP", "Icon!")
        }
    } finally {
        if FileExist(replacement)
            try FileDelete(replacement)
    }
    ExitApp()
}

ReplaceUpdateFile(source, target) {
    if !DllCall("MoveFileExW", "Str", source, "Str", target, "UInt", 0x9, "Int")
        throw OSError()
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
    return !quick && !playing && !settingsOpen && !captureOpen && IsGame(WinExist("A"))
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
    ApplyDialogTheme(dialog)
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

ValidateBindings(settings, library, groups := unset) {
    if !IsSet(groups)
        groups := folders
    used := Map()
    used.CaseSense := "Off"
    for binding in [[settings.Menu, "Открыть меню"], [settings.Play, "Воспроизвести выбранное"],
        [settings.Stop, "Остановить"]] {
        ValidateKey(binding[1], binding[2], used, binding[2] = "Остановить")
    }
    for folder in groups {
        if folder.Key != ""
            ValidateKey(folder.Key, "Папка " . folder.Name, used)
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

    for i, folder in folders {
        if folder.Key != "" {
            Hotkey(folder.Key, OpenQuick.Bind(i), "On")
            registered.Push(folder.Key)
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
    ApplyDialogTheme(dialog)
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

SecondsText(ms) {
    return RTrim(RTrim(Format("{},{:03}", ms // 1000, Mod(ms, 1000)), "0"), ",")
}

ParseDelay(value) {
    value := Trim(value)
    if !RegExMatch(value, "^([0-9]{1,4})(?:[.,]([0-9]{1,3}))?$", &parts)
        return -1
    ms := Integer(parts[1]) * 1000 + Integer(SubStr(parts[2] . "000", 1, 3))
    return ms <= 3600000 ? ms : -1
}

DelayEdited(*) {
    ms := ParseDelay(delayInput.Value)
    delayNote.Text := ms < 0 ? "Введите от 0 до 3600 секунд, до трёх знаков после запятой."
        : (ms = prefs.Delay ? "Текущий интервал  ·  " . SecondsText(ms) . " с"
        : "Нажмите «Применить». Сейчас действует интервал " . SecondsText(prefs.Delay) . " с.")
}

ApplyDelayInput(*) {
    ms := ParseDelay(delayInput.Value)
    if ms < 0 {
        DelayEdited()
        delayInput.Focus()
        return
    }
    SaveInterval(ms)
}

SaveInterval(ms, *) {
    global prefs
    updated := prefs.Clone()
    updated.Delay := ms
    try CommitPreferences(updated)
    catch Error {
        delayNote.Text := "Не удалось записать настройки. Проверьте доступ к папке CivilRP."
        return
    }
    prefs := updated
    delayInput.Value := SecondsText(ms)
    delayLink.Text := "Интервал  ·  " . SecondsText(ms) . " с"
    delayNote.Text := "Сохранено  ·  " . SecondsText(ms) . " с между строками"
    RedrawTheme()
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
    CloseQuick()
    global gameWindow
    if playing || settingsOpen || captureOpen
        return
    active := WinExist("A")
    if IsGame(active)
        gameWindow := active
    app.Show("Restore")
    RedrawTheme()
}

HideToTray(*) {
    app.Hide()
    return true
}

OnWindowSize(window, minMax, width, height) {
    if minMax = -1 {
        window.Hide()
        return
    }
    lift := height - 660
    right := width - 1052
    delayLink.Move(830 + right)
    for divider in separators
        divider.Move(, , 802 + right)
    sidebar.Move(, , , height)
    updateBtn.Move(, 568 + lift)
    updateStatus.Move(, 615 + lift)
    sceneList.Move(, , , 296 + lift)
    moveBtn.Move(, 582 + lift)
    nameEdit.Move(, , 556 + right)
    bodyEdit.Move(, , 556 + right, 254 + lift)
    lineHint.Move(, 481 + lift, 556 + right)
    markBtn.Move(, 521 + lift)
    sceneKey.Move(824 + right, 521 + lift)
    newBtn.Move(, 540 + lift)
    deleteBtn.Move(, 540 + lift)
    saveBtn.Move(, 578 + lift)
    playBtn.Move(850 + right, 578 + lift)
    status.Move(, 627 + lift, 802 + right)
    shortcutHint.Move(, , 792 + right)
}

AddStyledButton(options, caption, role := "") {
    control := app.AddButton(options, caption)
    hwnd := control.Hwnd
    buttonStyles[hwnd] := {Control: control, Role: role}
    return control
}

ShowSection(nextSection) {
    global section
    section := nextSection
    titles := Map("scenes", "Отыгровки", "options", "Параметры", "about", "О программе")
    sectionTitle.Text := titles[section]
    for key, controls in sectionControls {
        for control in controls
            control.Visible := key = section
    }
    RedrawTheme()
}

ToggleTheme(*) {
    global prefs
    updated := prefs.Clone()
    updated.Theme := prefs.Theme = "dark" ? "light" : "dark"
    try {
        CommitPreferences(updated)
        prefs := updated
        ApplyTheme()
    } catch Error {
        updateStatus.Text := "Не удалось сохранить тему."
    }
}

ApplyTheme() {
    global palette
    dark := prefs.Theme = "dark"
    palette := dark
        ? {Root: "151B27", Sidebar: "0D121C", Input: "0F1520", Text: "F4F7FF", Muted: "ADBBD1",
            Button: "202B3E", Border: "32415A", Selected: "203F65", Primary: "225CC5", Accent: "70C5FF", Disabled: "7F8DA0"}
        : {Root: "EDF2F8", Sidebar: "E0E8F3", Input: "FFFFFF", Text: "172D46", Muted: "47617A",
            Button: "F9FBFF", Border: "B3C3D7", Selected: "CCDFF6", Primary: "285BA8", Accent: "2257AF", Disabled: "6F8097"}
    app.BackColor := palette.Root
    for divider in separators
        divider.Opt("+Background" . palette.Border)
    sidebar.Opt("+Background" . palette.Sidebar)
    for label in mainLabels
        SetLabelTheme(label, palette.Text, palette.Root)
    for label in mutedLabels
        SetLabelTheme(label, palette.Muted, palette.Root)
    SetLabelTheme(brand, palette.Accent, palette.Sidebar)
    for label in [sideVersion, updateStatus]
        SetLabelTheme(label, palette.Muted, palette.Sidebar)

    for control in [delayInput, sceneList, nameEdit] {
        control.Opt("+Background" . palette.Input)
        control.SetFont("c" . palette.Text)
    }
    for control in [delayInput, sceneList, nameEdit, bodyEdit, fromPause, autoUpdates]
        try DllCall("UxTheme\SetWindowTheme", "Ptr", control.Hwnd, "WStr", dark ? "DarkMode_Explorer" : "Explorer",
            "Ptr", 0, "Int")
    for control in [fromPause, autoUpdates]
        control.SetFont("c" . palette.Text)

    colour := Rgb(palette.Text)
    format := Buffer(92, 0)  ; CHARFORMATW
    NumPut("UInt", format.Size, "UInt", 0x40000000, format)
    NumPut("UInt", colour, format, 20)
    SendMessage(0x443, 0, Rgb(palette.Input), bodyEdit.Hwnd)
    SendMessage(0x444, 0, format.Ptr, bodyEdit.Hwnd)
    SendMessage(0x444, 4, format.Ptr, bodyEdit.Hwnd)
    SetCaptionTheme(app)
    themeBtn.Text := dark ? "Тема: тёмная" : "Тема: светлая"
    RedrawTheme()
}

SetLabelTheme(control, ink, background) {
    control.SetFont("c" . ink)
    control.Opt("+Background" . background)
}

SetCaptionTheme(window) {
    dark := prefs.Theme = "dark" ? 1 : 0
    try {
        if DllCall("Dwmapi\DwmSetWindowAttribute", "Ptr", window.Hwnd, "UInt", 20, "Int*", &dark, "UInt", 4, "Int")
            DllCall("Dwmapi\DwmSetWindowAttribute", "Ptr", window.Hwnd, "UInt", 19, "Int*", &dark, "UInt", 4, "Int")
    }
}

ApplyDialogTheme(dialog) {
    dialog.BackColor := palette.Root
    SetCaptionTheme(dialog)
    for control in dialog {
        if control.Type = "Text"
            SetLabelTheme(control, palette.Text, palette.Root)
        else
            try DllCall("UxTheme\SetWindowTheme", "Ptr", control.Hwnd, "WStr",
                prefs.Theme = "dark" ? "DarkMode_Explorer" : "Explorer", "Ptr", 0, "Int")
    }
}

RedrawTheme() {
    ; AHK initializes the dialog buttons with standard styles when the window opens.
    for hwnd in buttonStyles {
        style := DllCall("GetWindowLongW", "Ptr", hwnd, "Int", -16, "UInt")
        if (style & 0xF) != 0xB
            SendMessage(0xF4, (style & 0xFFF0) | 0xB, 1, hwnd)
    }
    DllCall("RedrawWindow", "Ptr", app.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x85, "Int")
}

Rgb(hex) {
    number := Integer("0x" . hex)
    return ((number & 0xFF) << 16) | (number & 0xFF00) | ((number >> 16) & 0xFF)
}

DrawStyledButton(wParam, data, *) {
    if !data || !palette || NumGet(data, 0, "UInt") != 4
        return
    hwnd := NumGet(data, A_PtrSize = 8 ? 24 : 20, "Ptr")
    if !buttonStyles.Has(hwnd)
        return
    entry := buttonStyles[hwnd]
    hdc := NumGet(data, A_PtrSize = 8 ? 32 : 24, "Ptr")
    rect := data + (A_PtrSize = 8 ? 40 : 28)
    state := NumGet(data, 16, "UInt")
    pressed := state & 1
    disabled := state & 4
    primary := entry.Role = "primary" && !disabled
    active := entry.Role = section || entry.Role = "delay-" . prefs.Delay
    fill := primary ? palette.Primary : ((active || pressed) ? palette.Selected : palette.Button)
    ink := disabled ? palette.Disabled : (primary ? "FFFFFF" : palette.Text)
    fillBrush := DllCall("Gdi32\CreateSolidBrush", "UInt", Rgb(fill), "Ptr")
    edgeBrush := DllCall("Gdi32\CreateSolidBrush", "UInt", Rgb(active ? palette.Accent : palette.Border), "Ptr")
    try {
        DllCall("FillRect", "Ptr", hdc, "Ptr", rect, "Ptr", fillBrush)
        DllCall("FrameRect", "Ptr", hdc, "Ptr", rect, "Ptr", edgeBrush)
        DllCall("Gdi32\SetBkMode", "Ptr", hdc, "Int", 1)
        DllCall("Gdi32\SetTextColor", "Ptr", hdc, "UInt", Rgb(ink))
        font := DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")
        previousFont := font ? DllCall("Gdi32\SelectObject", "Ptr", hdc, "Ptr", font, "Ptr") : 0
        DllCall("DrawTextW", "Ptr", hdc, "WStr", entry.Control.Text, "Int", -1, "Ptr", rect, "UInt", 0x8825)
        if previousFont
            DllCall("Gdi32\SelectObject", "Ptr", hdc, "Ptr", previousFont)
        if state & 0x10 {
            focusRect := Buffer(16)
            DllCall("RtlMoveMemory", "Ptr", focusRect, "Ptr", rect, "UPtr", 16)
            DllCall("InflateRect", "Ptr", focusRect, "Int", -4, "Int", -4)
            DllCall("DrawFocusRect", "Ptr", hdc, "Ptr", focusRect)
        }
    } finally {
        DllCall("Gdi32\DeleteObject", "Ptr", fillBrush)
        DllCall("Gdi32\DeleteObject", "Ptr", edgeBrush)
    }
    return true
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
    global visibleScenes
    visibleScenes := []
    sceneList.Delete()
    for i, scene in scenes {
        if scene.Folder = currentFolder {
            visibleScenes.Push(i)
            sceneList.Add([scene.Name])
        }
    }
    folder := folders[currentFolder]
    folderBtn.Text := (StrLen(folder.Name) > 20 ? SubStr(folder.Name, 1, 19) . "…" : folder.Name) . "   ..."
    libraryTitle.Text := "В папке  ·  " . visibleScenes.Length . (folder.Key != "" ? "   ·   " . KeyLabel(folder.Key) : "")
}

LoadEditor(index) {
    global selected
    selected := index
    sceneList.Choose(SceneRow(index))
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
    moveBtn.Enabled := !playing && selected != 0 && folders.Length > 1
    saveBtn.Enabled := !playing && HasDraft()
    deleteBtn.Enabled := !playing && selected != 0
    playBtn.Enabled := !playing && Trim(bodyEdit.Text, " `t`r`n") != ""
}

SetIdleStatus() {
    status.Text := visibleScenes.Length
        ? "Чтобы изменить паузу между строками, нажмите «Интервал» вверху."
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
    target := sceneList.Value ? visibleScenes[sceneList.Value] : 0
    if !target || target = selected
        return
    if CanLeaveDraft() {
        LoadEditor(target)
        SetIdleStatus()
    } else {
        sceneList.Choose(SceneRow(selected))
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
    scene := {Name: name, Body: body, Key: draftKey, Folder: currentFolder}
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
    row := SceneRow(selected)
    UpdateList()
    LoadEditor(visibleScenes.Length ? visibleScenes[Min(row, visibleScenes.Length)] : 0)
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
    global folders
    if !FileExist(dataFile)
        return []
    rows := StrSplit(FileRead(dataFile, "UTF-8"), "`n", "`r")
    header := rows.RemoveAt(1)
    if header = "CivilRP 4" {
        groups := []
        items := []
        for row in rows {
            if row = ""
                continue
            fields := StrSplit(row, "`t")
            if fields.Length = 3 && fields[1] = "F" && fields[2] != ""
                groups.Push({Name: DecodeField(fields[2]), Key: fields[3]})
            else if fields.Length = 5 && fields[1] = "S" && fields[2] != "" && fields[3] != ""
                && IsInteger(fields[5]) && fields[5] >= 1 && fields[5] <= groups.Length
                items.Push({Name: DecodeField(fields[2]), Body: DecodeField(fields[3]), Key: fields[4], Folder: Integer(fields[5])})
            else
                throw Error("Повреждены данные папок или отыгровок.")
        }
        if !groups.Length
            throw Error("Отсутствует список папок.")
        folders := groups
        return items
    }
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
        loaded.Push({Name: DecodeField(fields[1]), Body: body, Key: key, Folder: 1})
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
        return {Menu: "F8", Play: "F10", Stop: "F9", FromPause: 1, Delay: 1500, AutoUpdate: 1, Theme: "dark"}
    fields := StrSplit(RTrim(FileRead(prefsFile, "UTF-8"), "`r`n"), "`t")
    if (fields.Length < 4 || fields.Length > 7) || !(fields[4] = "0" || fields[4] = "1")
        throw Error("Повреждён файл настроек.")
    raw := fields.Length >= 5 ? fields[5] : "2"
    if RegExMatch(raw, "^([0-9]{1,7})ms$", &match) && Integer(match[1]) <= 3600000
        delay := Integer(match[1])
    else if raw ~= "^[123]$"
        delay := intervals[Integer(raw)]  ; legacy preset number
    else
        throw Error("Недопустимый интервал отправки.")
    autoUpdate := fields.Length >= 6 ? Integer(fields[6]) : 1
    if autoUpdate != 0 && autoUpdate != 1
        throw Error("Недопустимая настройка автообновления.")
    theme := fields.Length = 7 ? fields[7] : "dark"
    if theme != "dark" && theme != "light"
        throw Error("Недопустимая тема оформления.")
    return {Menu: fields[1], Play: fields[2], Stop: fields[3], FromPause: Integer(fields[4]),
        Delay: delay, AutoUpdate: autoUpdate, Theme: theme}
}

CommitPreferences(settings) {
    WriteData(prefsFile, settings.Menu . "`t" . settings.Play . "`t" . settings.Stop . "`t" . settings.FromPause . "`t" . settings.Delay . "ms"
        . "`t" . settings.AutoUpdate . "`t" . settings.Theme . "`n")
}

CommitScenes(updated, groups := unset) {
    if !IsSet(groups)
        groups := folders
    text := "CivilRP 4`n"
    for folder in groups
        text .= "F`t" . EncodeField(folder.Name) . "`t" . folder.Key . "`n"
    for scene in updated
        text .= "S`t" . EncodeField(scene.Name) . "`t" . EncodeField(scene.Body) . "`t" . scene.Key . "`t" . scene.Folder . "`n"
    try {
        if FileExist(dataFile) && !FileExist(dataFile . ".pre44") && SubStr(FileRead(dataFile, "UTF-8"), 1, 9) != "CivilRP 4"
            FileCopy(dataFile, dataFile . ".pre44")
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

    interval := prefs.Delay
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

SceneRow(index) {
    for row, id in visibleScenes
        if id = index
            return row
    return 0
}

ShowFolder(i, index := 0) {
    global currentFolder
    currentFolder := i
    UpdateList()
    LoadEditor(index ? index : (visibleScenes.Length ? visibleScenes[1] : 0))
    SetIdleStatus()
}

FolderMenu(*) {
    ChooseFolder(false)
}

MoveMenu(*) {
    ChooseFolder(true)
}

ChooseFolder(moving) {
    choices := Menu()
    for i, folder in folders {
        label := i . ". " . StrReplace(folder.Name, "&", "&&")
        choices.Add(label, SelectFolder.Bind(i, moving))
        if i = currentFolder {
            choices.Check(label)
            choices.Disable(label)
        }
    }
    choices.Show()
}

SelectFolder(i, moving, *) {
    global scenes
    if !CanLeaveDraft()
        return
    if !moving {
        ShowFolder(i)
        return
    }
    if !selected
        return
    updated := scenes.Clone()
    updated[selected] := scenes[selected].Clone()
    updated[selected].Folder := i
    if CommitScenes(updated) {
        scenes := updated
        ShowFolder(i, selected)
    }
}

FolderDialog(adding, *) {
    global settingsOpen
    if settingsOpen || playing || !CanLeaveDraft()
        return
    settingsOpen := true
    id := adding ? folders.Length + 1 : currentFolder
    draft := adding ? {Name: "", Key: ""} : folders[id].Clone()
    dialog := Gui("+Owner" . app.Hwnd . " -MinimizeBox -MaximizeBox", adding ? "Новая папка" : "Настройки папки")
    dialog.SetFont("s10", "Segoe UI")
    dialog.AddText("w370", "Название папки")
    field := dialog.AddEdit("xm w370 Limit32", draft.Name)
    field.Enabled := id != 1
    dialog.AddText("xm y+16 w370", "Бинд для открытия списка в Minecraft")
    button := dialog.AddButton("xm w370 h34", KeyLabel(draft.Key))
    button.OnEvent("Click", (*) => CaptureKey(dialog, Assign, true))
    dialog.AddButton("xm y+22 w114 h32 Default", "Сохранить").OnEvent("Click", Save)
    dialog.AddButton("x+8 yp w108 h32", "Отмена").OnEvent("Click", Cancel)
    if !adding && id > 1
        dialog.AddButton("x+14 yp w126 h32", "Удалить папку").OnEvent("Click", Remove)
    dialog.OnEvent("Close", Cancel)
    dialog.OnEvent("Escape", Cancel)
    ApplyDialogTheme(dialog)
    field.Opt("+Background" . palette.Input)
    field.SetFont("c" . palette.Text)
    app.Opt("+Disabled")
    dialog.Show()

    Assign(key) {
        draft.Key := key
        button.Text := KeyLabel(key)
    }

    Cancel(*) {
        CloseSettings(dialog)
    }

    Save(*) {
        global folders
        draft.Name := Trim(field.Value, " `t")
        if draft.Name = "" {
            MsgBox("Введите название папки.", "CivilRP", "Owner" . dialog.Hwnd)
            return
        }
        for i, item in folders {
            if i != id && item.Name = draft.Name {
                MsgBox("Папка с таким названием уже есть.", "CivilRP", "Owner" . dialog.Hwnd)
                return
            }
        }
        groups := folders.Clone()
        if adding
            groups.Push(draft)
        else
            groups[id] := draft
        try ValidateBindings(prefs, scenes, groups)
        catch Error as err {
            MsgBox(err.Message, "CivilRP", "Icon! Owner" . dialog.Hwnd)
            return
        }
        if CommitScenes(scenes, groups) {
            folders := groups
            RegisterBindings()
            Cancel()
            ShowFolder(id, adding ? 0 : selected)
        }
    }

    Remove(*) {
        global folders, scenes
        if MsgBox("Удалить папку «" . folders[id].Name . "»? Отыгровки перейдут в «Без папки».",
            "CivilRP", "YesNo Default2 Owner" . dialog.Hwnd) != "Yes"
            return
        groups := folders.Clone()
        groups.RemoveAt(id)
        updated := []
        for scene in scenes {
            item := scene.Clone()
            if item.Folder >= id
                item.Folder := item.Folder = id ? 1 : item.Folder - 1
            updated.Push(item)
        }
        if CommitScenes(updated, groups) {
            folders := groups
            scenes := updated
            RegisterBindings()
            Cancel()
            ShowFolder(1, selected)
        }
    }
}

; Use a separate foreground picker. The main editor stays hidden.
OpenQuick(i, *) {
    global quick, gameWindow
    hwnd := WinExist("A")
    if !IsGame(hwnd) || quick || playing
        return
    gameWindow := hwnd
    ids := []
    for index, scene in scenes
        if scene.Folder = i
            ids.Push(index)
    ; Only wait when auto-repeat could immediately choose or cancel a row.
    trigger := RegExReplace(folders[i].Key, "^[!^+#]+")
    if trigger ~= "i)^([1-9]|sc001|sc01C|sc11C)$"
        KeyWait(trigger)
    if !WinActive("ahk_id " . hwnd) || playing || quick
        return
    panel := Gui("+AlwaysOnTop -MinimizeBox -MaximizeBox", "CivilRP — " . folders[i].Name)
    panel.OnEvent("Close", CloseQuick)
    panel.OnEvent("Escape", CloseQuick)
    SetCaptionTheme(panel)
    panel.BackColor := palette.Root
    panel.MarginX := 12
    panel.MarginY := 12
    panel.SetFont("s12 w650 c" . palette.Text, "Segoe UI")
    panel.AddText("xm w328 h28 +0x8000 +0x80", folders[i].Name)
    panel.SetFont("s10 norm c" . palette.Text)
    rows := []
    if !ids.Length
        panel.AddText("xm y+8 w328 h32", "В этой папке пока нет отыгровок.")
    Loop Min(ids.Length, 9) {
        row := panel.AddText("xm y+3 w328 h32 +0x200 +0x8000 +0x80 Background" . palette.Input)
        row.OnEvent("Click", PickQuick.Bind(A_Index))
        rows.Push(row)
    }
    panel.SetFont("s9 c" . palette.Muted)
    hint := panel.AddText("xm y+12 w328 h22", "")
    Critical("On")
    app.Hide()
    quick := {Panel: panel, Ids: ids, Rows: rows, Hint: hint, Pos: 1, Start: 1, Game: hwnd, Misses: 0}
    DrawQuick()
    try {
        panel.Show("AutoSize Center")
        try PlaceQuick(quick)
        WinActivate(panel.Hwnd)
        SetTimer(CheckQuick, 200)
    } catch Error {
        CloseQuick()
        TrayTip("Не удалось показать список. Попробуйте оконный режим Minecraft.", "CivilRP")
    }
}

PlaceQuick(q) {
    WinGetClientPos(&x, &y, &w, &h, "ahk_id " . q.Game)
    ; Use physical window bounds for both windows, including monitors left of the primary.
    bounds := Buffer(16)
    if !DllCall("GetWindowRect", "Ptr", q.Panel.Hwnd, "Ptr", bounds)
        throw OSError()
    pw := NumGet(bounds, 8, "Int") - NumGet(bounds, 0, "Int")
    ph := NumGet(bounds, 12, "Int") - NumGet(bounds, 4, "Int")
    monitor := DllCall("MonitorFromWindow", "Ptr", q.Game, "UInt", 2, "Ptr")
    info := Buffer(40, 0)
    NumPut("UInt", 40, info)
    if !DllCall("GetMonitorInfoW", "Ptr", monitor, "Ptr", info)
        throw OSError()
    left := NumGet(info, 4, "Int")
    top := NumGet(info, 8, "Int")
    right := NumGet(info, 12, "Int")
    bottom := NumGet(info, 16, "Int")
    px := Max(left, Min(right - pw, x + (w - pw) // 2))
    py := Max(top, Min(bottom - ph, y + (h - ph) // 2))
    ; HWND_TOPMOST, SWP_SHOWWINDOW | SWP_NOACTIVATE | SWP_NOSIZE
    if !DllCall("SetWindowPos", "Ptr", q.Panel.Hwnd, "Ptr", -1, "Int", px, "Int", py,
        "Int", 0, "Int", 0, "UInt", 0x51)
        throw OSError()
}

QuickActive() {
    return quick && (WinActive("ahk_id " . quick.Game) || WinActive("ahk_id " . quick.Panel.Hwnd))
}

DrawQuick(step := 0) {
    if !quick
        return
    q := quick
    count := q.Ids.Length
    if !count {
        q.Hint.Text := "Esc   Закрыть"
        return
    }
    q.Pos := Mod(q.Pos - 1 + step + count, count) + 1
    q.Start := ((q.Pos - 1) // 9) * 9 + 1
    for n, row in q.Rows {
        i := q.Start + n - 1
        active := i = q.Pos
        row.Opt("+Background" . (active ? palette.Primary : palette.Input))
        row.SetFont(active ? "cFFFFFF" : "c" . palette.Text)
        row.Text := i > count ? "" : "   " . n . "     " . scenes[q.Ids[i]].Name
        row.Redraw()
    }
    q.Hint.Text := "Стрелки   ·   Enter запуск   ·   Esc выход     " . q.Pos . "/" . count
}

CheckQuick() {
    if !quick
        return
    if !IsGame(quick.Game) {
        CloseQuick()
        return
    }
    ; Ignore transient focus changes while Windows switches foreground windows.
    if QuickActive()
        quick.Misses := 0
    else if ++quick.Misses >= 4
        CloseQuick()
}

CloseQuick(*) {
    global quick
    if !quick
        return
    SetTimer(CheckQuick, 0)
    q := quick
    restore := WinActive("ahk_id " . q.Panel.Hwnd)
    quick := 0
    q.Panel.Destroy()
    if restore && IsGame(q.Game) {
        try {
            WinActivate(q.Game)
            WinWaitActive(q.Game, , 1)
        }
    }
}

PickQuick(number := 0, *) {
    if !QuickActive()
        return
    q := quick
    i := number ? q.Start + number - 1 : q.Pos
    if i > q.Ids.Length
        return
    CloseQuick()
    if WinActive("ahk_id " . q.Game)
        PlaySaved(q.Ids[i])
}

#HotIf QuickActive()
Up::DrawQuick(-1)
Down::DrawQuick(1)
Esc::CloseQuick()
Enter::PickQuick()
NumpadEnter::PickQuick()
1::PickQuick(1)
2::PickQuick(2)
3::PickQuick(3)
4::PickQuick(4)
5::PickQuick(5)
6::PickQuick(6)
7::PickQuick(7)
8::PickQuick(8)
9::PickQuick(9)
#HotIf
